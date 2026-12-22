#!/usr/bin/env bash
# Make Linux expose the Laroal USB handbrake's lever as an analog axis.
#
# The handbrake (USB id 1eaf:0024, "LeafLabs Maple") labels two axes "Slider";
# Linux keeps only the first, and the lever is the second. The kernel quirk
# HID_QUIRK_INCREMENT_USAGE_ON_DUPLICATE (BIT(20) = 0x100000) renames the
# duplicate to "Dial", which shows up as ABS_RUDDER. usbhid is built into the
# CachyOS kernel, so the quirk goes on the kernel command line. See README.md.
#
# Usage: sudo ./apply.sh   (then reboot)
set -euo pipefail

QUIRK="usbhid.quirks=0x1eaf:0x0024:0x100000"
CONF=/etc/default/limine

if [[ $EUID -ne 0 ]]; then
    echo "run with sudo" >&2
    exit 1
fi

if grep -qF "$QUIRK" "$CONF"; then
    echo "already in $CONF, nothing to do"
    exit 0
fi

cp "$CONF" "$CONF.bak"
# Append the quirk inside the quotes at the end of the KERNEL_CMDLINE[default] line.
sed -i "/^KERNEL_CMDLINE\[default\]/ s|\"\$| $QUIRK\"|" "$CONF"

if ! grep -qF "$QUIRK" "$CONF"; then
    echo "could not edit $CONF (no KERNEL_CMDLINE[default] line?), restoring backup" >&2
    mv "$CONF.bak" "$CONF"
    exit 1
fi

grep '^KERNEL_CMDLINE' "$CONF"
limine-update
echo "done, backup at $CONF.bak; reboot to apply"
