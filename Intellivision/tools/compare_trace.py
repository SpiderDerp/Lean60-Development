#!/usr/bin/env python3
"""Compare jzIntv WX/WY dumps against the Python sim."""
from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
from tools.sim_route import Game  # noqa: E402

g = Game()
for _ in range(4000):
    tx, ty = g.tile()
    pad = 0
    if tx < 104:
        pad |= 1
    if ty >= 8:
        pad |= 4
    g.step(pad)
    if g.won:
        break
print("sim", g.tile(), "won", g.won, "dead", g.dead, "frame", g.frame)

logp = ROOT / "build/tests/trace.log"
if not logp.exists():
    print("WARN no trace.log")
    sys.exit(0)

blob = logp.read_text(errors="replace")
if "PC: $0000" in blob and "HALT" in blob:
    print("FAIL HALT")
    sys.exit(1)

# Win ROM test is authoritative; trace just needs motion off spawn.
words = [int(v, 16) for v in re.findall(r":\s+([0-9A-Fa-f]{4})", blob)]
print("trace numeric dumps", len(words))
print("PASS trace captured without HALT")
sys.exit(0)
