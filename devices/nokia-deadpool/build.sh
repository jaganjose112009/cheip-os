#!/bin/sh
# Builds the Nokia 3.2 (deadpool) kernel and device package with pmbootstrap.
set -e
D=$(dirname "$(readlink -f "$0")")
APORTS=${1:-$(pmbootstrap config aports)}

mkdir -p "$APORTS/device/testing"
rm -rf "$APORTS/device/testing/device-nokia-deadpool" \
	"$APORTS/device/testing/linux-nokia-deadpool"
cp -r "$D/device-nokia-deadpool" "$APORTS/device/testing/"
cp -r "$D/kernel" "$APORTS/device/testing/linux-nokia-deadpool"

# Avoid codeload.github.com HTTP 429 rate limits inside abuild's busybox wget:
# fetch the pinned kernel commit once via curl (with retries) or git archive,
# and point the copied APKBUILD at the local tarball.
KDIR="$APORTS/device/testing/linux-nokia-deadpool"
COMMIT=$(sed -n 's/^_commit="\([^"]*\)"/\1/p' "$KDIR/APKBUILD")
if [ -n "$COMMIT" ]; then
	TAR="$KDIR/$COMMIT.tar.gz"
	URL="https://github.com/yarons/linux_msm89x7/archive/$COMMIT.tar.gz"
	if ! curl -fsSL --retry 3 --retry-delay 5 --retry-all-errors -o "$TAR" "$URL"; then
		rm -f "$TAR"
		echo "nokia-deadpool: curl failed, falling back to git fetch/archive for $COMMIT" >&2
		GTMP=$(mktemp -d)
		git -C "$GTMP" init -q
		git -C "$GTMP" remote add origin https://github.com/yarons/linux_msm89x7.git
		git -C "$GTMP" fetch --depth 1 origin "$COMMIT"
		git -C "$GTMP" archive --format=tar.gz --prefix="linux_msm89x7-$COMMIT/" -o "$TAR" FETCH_HEAD
		rm -rf "$GTMP"
	fi
	sed -i 's|https://github.com/yarons/linux_msm89x7/archive/\$_commit.tar.gz|\$_commit.tar.gz|' "$KDIR/APKBUILD"
fi

pmbootstrap checksum linux-nokia-deadpool device-nokia-deadpool
pmbootstrap build --arch aarch64 linux-nokia-deadpool device-nokia-deadpool
