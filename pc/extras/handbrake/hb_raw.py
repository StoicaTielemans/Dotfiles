#!/usr/bin/env python3
"""Read the handbrake's raw HID reports for 20 s and decode every field,
printing a line only when a value changes. Report layout comes from the
device's own descriptor: id 0x14, 32 buttons, 4-bit hat, 4x10-bit axes
(X, Y, RX, RY), 2x10-bit sliders."""
import os, select, sys, time

dev = sys.argv[1] if len(sys.argv) > 1 else os.path.realpath("/dev/input/by-id/usb-LeafLabs_Maple-hidraw")
fd = os.open(dev, os.O_RDONLY)
end = time.time() + 20
last = None
print(f"reading {dev} for 20 s - pull the handbrake slowly now")
while time.time() < end:
    r, _, _ = select.select([fd], [], [], 0.5)
    if not r:
        continue
    data = os.read(fd, 64)
    if data[0] != 0x14:
        print("other report:", data.hex())
        continue
    bits = int.from_bytes(data[1:], "little")
    def take(off, n):
        return (bits >> off) & ((1 << n) - 1)
    fields = {
        "btn": take(0, 32),
        "hat": take(32, 4),
        "X": take(36, 10), "Y": take(46, 10),
        "RX": take(56, 10), "RY": take(66, 10),
        "slider1": take(76, 10), "slider2": take(86, 10),
    }
    if fields != last:
        print(" ".join(f"{k}={v}" for k, v in fields.items()), "| raw", data.hex())
        last = fields
os.close(fd)
