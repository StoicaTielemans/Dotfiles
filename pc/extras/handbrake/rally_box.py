#!/usr/bin/env python3
"""Rally Box: merge the USB handbrake and the xin-mo shifter into one clean
virtual controller.

Why: in Assetto Corsa Rally (Proton) the handbrake's lever, on ABS_RUDDER as
the 6th of 6 axes (5 of them dead), got mixed up with the T300RS accelerator.
The virtual device has exactly one axis (ABS_X = handbrake, 0..1023) and the
shifter's 12 buttons, nothing else. Both real devices are grabbed, so games
only see their input through this device.

The T300RS wheel is deliberately left out: merging it would cut off its force
feedback. Needs the kernel quirk from README.md (it creates ABS_RUDDER). A small dead zone hides the sensor's rest noise.

Runs as a systemd user service (rally-box.service). The user already has rw on
/dev/uinput via an ACL, so no root is needed. Unplugging either device is
fine: it is reopened when it comes back, and the virtual device stays up.
"""
import select
import sys
import time

from evdev import AbsInfo, InputDevice, UInput, ecodes as e

HANDBRAKE = "/dev/input/by-id/usb-LeafLabs_Maple-event-joystick"
SHIFTER = "/dev/input/by-id/usb-xin-mo.com_SHH_Shifter_Controller-event-joystick"

# The handbrake's lever after the usbhid quirk (the renamed 2nd "Slider").
IN_AXIS = e.ABS_RUDDER
# Where it goes on the virtual device. If the game still mixes it up with the
# wheel, try e.ABS_RX or e.ABS_THROTTLE (axes the T300RS doesn't have).
OUT_AXIS = e.ABS_X
AXIS_MAX = 1023
# The Hall sensor flickers 0..2 at rest. Raw values up to DEADZONE count as 0;
# the rest is stretched back over 0..AXIS_MAX so full pull still reaches 1023.
DEADZONE = 10

# The shifter's buttons, passed through 1:1. The handbrake's own button 1
# (pressed at full pull) is dropped so it can't be bound by accident.
SHIFTER_KEYS = list(range(e.BTN_TRIGGER, e.BTN_BASE6 + 1))  # 288..299
SHIFTER_KEY_SET = set(SHIFTER_KEYS)


def log(*args):
    """Diagnostics go to stderr, which systemd puts in the journal."""
    print(*args, file=sys.stderr, flush=True)


def shape(raw):
    """Raw lever value -> output value, with the rest dead zone applied."""
    if raw <= DEADZONE:
        return 0
    return min(AXIS_MAX, round((raw - DEADZONE) * AXIS_MAX / (AXIS_MAX - DEADZONE)))


def try_open(path):
    """Open and grab a source device; None if it isn't there (yet)."""
    try:
        dev = InputDevice(path)
    except OSError:
        return None
    try:
        # Exclusive grab: other readers (SDL in Proton, Steam) stop getting
        # events from the real device, so there's no double input.
        dev.grab()
    except OSError as err:
        log(f"cannot grab {path}: {err}")
        dev.close()
        return None
    log(f"opened {path} ({dev.name})")
    return dev


def main():
    caps = {
        e.EV_KEY: SHIFTER_KEYS,
        e.EV_ABS: [(OUT_AXIS, AbsInfo(value=0, min=0, max=AXIS_MAX, fuzz=0, flat=0, resolution=0))],
    }
    # 0x1209 is the pid.codes open-source vendor id; product is arbitrary.
    ui = UInput(caps, name="Rally Box", vendor=0x1209, product=0xBA11, version=1, bustype=e.BUS_USB)
    log(f"created virtual device {ui.device.path}")

    sources = {HANDBRAKE: None, SHIFTER: None}
    last_out = None  # last axis value sent; noise inside the dead zone sends nothing
    while True:
        # (Re)open anything missing. Cheap: just a failed open() per second.
        for path, dev in sources.items():
            if dev is None:
                dev = try_open(path)
                sources[path] = dev
                if dev is not None and path == HANDBRAKE:
                    # Start from the lever's current position, not 0.
                    last_out = shape(dev.absinfo(IN_AXIS).value)
                    ui.write(e.EV_ABS, OUT_AXIS, last_out)
                    ui.syn()

        live = {dev.fd: (path, dev) for path, dev in sources.items() if dev is not None}
        if not live:
            time.sleep(1)
            continue
        ready, _, _ = select.select(list(live), [], [], 1.0)

        for fd in ready:
            path, dev = live[fd]
            try:
                events = list(dev.read())
            except OSError:
                # Unplugged. Release it and let the loop reopen it later.
                log(f"lost {path}")
                try:
                    dev.close()
                except OSError:
                    pass
                sources[path] = None
                if path == HANDBRAKE:
                    # Don't leave the handbrake stuck "on" in the game.
                    last_out = 0
                    ui.write(e.EV_ABS, OUT_AXIS, 0)
                    ui.syn()
                continue

            changed = False
            for ev in events:
                if path == HANDBRAKE and ev.type == e.EV_ABS and ev.code == IN_AXIS:
                    out = shape(ev.value)
                    if out != last_out:
                        ui.write(e.EV_ABS, OUT_AXIS, out)
                        last_out = out
                        changed = True
                elif path == SHIFTER and ev.type == e.EV_KEY and ev.code in SHIFTER_KEY_SET:
                    ui.write(e.EV_KEY, ev.code, ev.value)
                    changed = True
            if changed:
                ui.syn()


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
