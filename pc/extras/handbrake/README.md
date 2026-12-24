# USB handbrake on Linux

Laroal "64 Bit PC USB Handbrake" (Amazon.de, bought 2026-11-21). Board inside:
`TV5-1.2`, WCH CH549G, Hall sensors U1/U4, button SW1.

## The bug

It shows up as USB `1eaf:0024` "LeafLabs Maple". Its HID descriptor declares
32 buttons, a hat, X/Y/RX/RY, and **two axes that are both labelled `Slider`
(0x36)**. Linux maps the first to `ABS_THROTTLE` and drops the second. The
lever is that second slider (0-1023), so on Linux only button 1 gets through
(the firmware presses it at full pull) and games see on/off. Windows numbers
duplicate axes, so it works there.

## The fix

Kernel quirk `HID_QUIRK_INCREMENT_USAGE_ON_DUPLICATE` (`BIT(20)` = `0x100000`)
renames the duplicate to `Dial`, which becomes `ABS_RUDDER`. `usbhid` is built
into the CachyOS kernel, so it goes on the kernel command line:

```
usbhid.quirks=0x1eaf:0x0024:0x100000
```

```sh
sudo ./apply.sh   # adds it to /etc/default/limine and runs limine-update
reboot
```

`/etc/default/limine` is deliberately not symlinked here: `limine-update`
reads it as root on every kernel update, and a broken link would rebuild the
boot entries without `root=`. It also holds this machine's root UUID.

Undo: remove the quirk from `/etc/default/limine` and run `sudo limine-update`
(or restore `/etc/default/limine.bak`).

## Rally Box (one virtual controller)

With the quirk alone, Assetto Corsa Rally (Proton) mixed the handbrake up with
the T300RS accelerator: the lever is the 6th of the handbrake's 6 axes, next
to 5 dead ones. `rally_box.py` grabs the handbrake and the xin-mo shifter and
re-exposes them as one device, **"Rally Box"**, with exactly one axis
(`ABS_X` = handbrake, 0-1023) and the shifter's 12 buttons. The handbrake's
own full-pull button is dropped. It survives unplugging either device.

The T300RS is left out on purpose: merging it would cut off its force feedback.

```sh
systemctl --user enable --now ~/Dotfiles/pc/extras/handbrake/rally-box.service
systemctl --user status rally-box      # logs: journalctl --user -u rally-box
systemctl --user disable --now rally-box   # back to the raw devices
```

In the game, bind handbrake and gears on "Rally Box". If it still crosses
with the wheel, change `OUT_AXIS` in `rally_box.py` to `ABS_RX` or
`ABS_THROTTLE` and restart the service.

## Checking it

```sh
evtest /dev/input/by-id/usb-LeafLabs_Maple-event-joystick   # pull: ABS_RUDDER 0..1023
sudo python3 hb_raw.py                                       # raw reports, decoded
```
