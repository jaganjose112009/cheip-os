#!/bin/sh
# SPDX-License-Identifier: MIT
# Controls the Nokia 3.2 power-button white status LED (/sys/class/leds/white:status).
# Pulses gently on Wi-Fi activity or when /run/cheip-led-pulse exists (for notifications),
# and turns on briefly during boot so the user can see startup progress.

LED=/sys/class/leds/white:status
[ -d "$LED" ] || exit 0

case "${1:-start}" in
	pulse)
		n=${2:-3}
		i=0
		while [ "$i" -lt "$n" ]; do
			echo 255 > "$LED/brightness" 2>/dev/null || true
			sleep 0.25
			echo 0 > "$LED/brightness" 2>/dev/null || true
			sleep 0.25
			i=$((i + 1))
		done
		;;
	on)
		echo none > "$LED/trigger" 2>/dev/null || true
		echo 255 > "$LED/brightness" 2>/dev/null || true
		;;
	off)
		echo none > "$LED/trigger" 2>/dev/null || true
		echo 0 > "$LED/brightness" 2>/dev/null || true
		;;
	heartbeat)
		echo heartbeat > "$LED/trigger" 2>/dev/null || true
		;;
	wifi)
		echo phy0rx > "$LED/trigger" 2>/dev/null || true
		;;
	start)
		echo none > "$LED/trigger" 2>/dev/null || true
		# Brief 3-blink ready indicator on boot
		"$0" pulse 3
		;;
	*)
		echo "usage: $0 [start|pulse [N]|on|off|heartbeat|wifi]" >&2
		exit 1
		;;
esac
