#!/bin/sh
# SPDX-License-Identifier: MIT
#
# Nokia 3.2 (deadpool) keeps its non-redistributable Qualcomm firmware on its
# own Android partitions: modem_b (vfat), vendor_b (ext4), and persist (ext4).
# Mount them strictly read-only (noload on ext4), symlink the blobs into a
# tmpfs under /run/nokia-deadpool-firmware/target, point firmware_class there,
# and start the WCNSS remoteproc + GPU/BT/Wi-Fi drivers.
# Nothing is written to the phone's stock partitions.

BASE=/run/nokia-deadpool-firmware
TARGET=$BASE/target
# On this A/B layout crDroid/stock modem and vendor live on slot _b.
SLOT=_b

log() { echo "nokia-deadpool-firmware: $*" | tee /dev/kmsg >&2; }

partdev() {
	for p in /sys/class/block/*; do
		if grep -qx "PARTNAME=$1" "$p/uevent" 2>/dev/null; then
			echo "/dev/${p##*/}"
			return 0
		fi
	done
	return 1
}

mount_ro() {
	dir=$BASE/$1
	mountpoint -q "$dir" && return 0
	if ! dev=$(partdev "$1"); then
		log "partition $1 not found"
		return 1
	fi
	mkdir -p "$dir"
	mount -t "$2" -o "ro,nodev,noexec,nosuid${3:+,$3}" "$dev" "$dir" ||
		log "could not mount $1 ($dev)"
}

link() {
	[ -e "$1" ] || return 0
	mkdir -p "$(dirname "$2")"
	ln -sfn "$1" "$2"
}

link_split() {
	for f in "$1".*; do
		[ -e "$f" ] && link "$f" "$TARGET/${f##*/}"
	done
}

link_split_qcom() {
	for f in "$1".*; do
		[ -e "$f" ] && link "$f" "$TARGET/qcom/${f##*/}"
	done
}

link_all() {
	mountpoint -q "$BASE" || {
		mkdir -p "$BASE"
		mount -t tmpfs -o mode=755,nodev,noexec,nosuid none "$BASE"
	}

	mount_ro "modem$SLOT" vfat
	mount_ro "vendor$SLOT" ext4 noload
	mount_ro persist ext4 noload

	img="$BASE/modem$SLOT/image"
	for fw in wcnss adsp venus modem; do
		link_split "$img/$fw"
	done
	link "$img/mba.mbn" "$TARGET/mba.mbn"

	# Wi-Fi calibration/NV data from persist partition
	if [ -s "$BASE/persist/WCNSS_qcom_wlan_nv.bin" ]; then
		link "$BASE/persist/WCNSS_qcom_wlan_nv.bin" "$TARGET/wlan/prima/WCNSS_qcom_wlan_nv.bin"
	fi
	if [ -s "$BASE/persist/WCNSS_wlan_dictionary.dat" ]; then
		link "$BASE/persist/WCNSS_wlan_dictionary.dat" "$TARGET/wlan/prima/WCNSS_wlan_dictionary.dat"
	fi

	# Adreno 504/505 GPU firmware from vendor_b
	vfw="$BASE/vendor$SLOT/firmware"
	for f in a530_pfp.fw a530_pm4.fw; do
		link "$vfw/$f" "$TARGET/qcom/$f"
		link "$vfw/$f" "$TARGET/$f"
	done
	link_split_qcom "$vfw/a506_zap"

	printf '%s' "$TARGET" > /sys/module/firmware_class/parameters/path
	log "firmware linked from modem$SLOT, vendor$SLOT, and persist"
}

start_subsystems() {
	modprobe qcom_wcnss_pil 2>/dev/null || true
	modprobe wcn36xx 2>/dev/null || true
	modprobe btqcomsmd 2>/dev/null || true

	for r in /sys/class/remoteproc/remoteproc*; do
		[ -e "$r/state" ] || continue
		name=$(cat "$r/name" 2>/dev/null)
		fw=$(cat "$r/firmware" 2>/dev/null)
		state=$(cat "$r/state" 2>/dev/null)
		case "$name:$fw" in
			*pronto*:*|*wcnss*:*|*:*wcnss*)
				if [ "$state" = offline ]; then
					echo start > "$r/state" 2>/dev/null ||
						log "could not start $name ($fw)"
				fi
				;;
		esac
	done

	# Load unified msm driver (MDP5 + ST7703 + Adreno 504 on one DRM card)
	if [ ! -e /dev/dri/renderD128 ]; then
		modprobe msm separate_gpu_kms=0 2>/dev/null || true
	fi
}

case "${1:-start}" in
	start)
		link_all
		start_subsystems
		;;
	link)
		link_all
		;;
	*)
		echo "usage: $0 [start|link]" >&2
		exit 1
		;;
esac
