#!/usr/bin/env python3
"""Minimal .bin/.cfg to .rom (Intellicart) wrapper."""
import sys
from pathlib import Path

src = Path(sys.argv[1])
dst = Path(sys.argv[2])
data = src.read_bytes()
# Intellicart ROM: 16-byte header + data. Many loaders also accept raw.
header = bytes(
    [
        0xA8,
        0x41,
        0x50,
        0x50,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
        0x00,
    ]
)
dst.write_bytes(header + data)
print(f"wrote {dst} ({len(data)} bytes payload)")
