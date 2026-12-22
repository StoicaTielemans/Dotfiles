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

## Checking it

```sh
evtest /dev/input/by-id/usb-LeafLabs_Maple-event-joystick   # pull: ABS_RUDDER 0..1023
sudo python3 hb_raw.py                                       # raw reports, decoded
```
