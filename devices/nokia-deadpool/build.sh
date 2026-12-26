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

pmbootstrap checksum linux-nokia-deadpool device-nokia-deadpool
pmbootstrap build --arch aarch64 linux-nokia-deadpool device-nokia-deadpool
