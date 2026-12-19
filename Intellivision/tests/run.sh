#!/bin/sh
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
make AUTOPLAY=0 DEBUG=0
make auto
BIN="$ROOT/vendor/jzintv-20200712-osx-sdl2/bin"
export DYLD_FRAMEWORK_PATH="$ROOT/vendor/frameworks"
OUT="$ROOT/build/tests"
mkdir -p "$OUT"
fail=0

if grep -E "DATA [0-9]+,1[6-9]|DATA [0-9]+,3[0-9]" autoplay.bas; then
  echo "FAIL: auto_script contains warp-range pad bits"
  fail=1
fi

SYM="$ROOT/build/lean60.sym"
GS=$(awk '/var_GAME_STATE/{print $1}' "$SYM" | tail -1)
WX=$(awk '/var_\&WX/{print $1}' "$SYM" | tail -1)
WY=$(awk '/var_\&WY/{print $1}' "$SYM" | tail -1)
DT=$(awk '/var_DEATHS/{print $1}' "$SYM" | tail -1)
RF=$(awk '/var_\&RUN_FRAMES/{print $1}' "$SYM" | tail -1)
echo "symbols GAME_STATE=$GS WX=$WX WY=$WY DEATHS=$DT RUN=$RF"

python3 - "$GS" "$WX" "$WY" "$DT" "$RF" <<'PY'
import sys, pathlib
gs, wx, wy, dt, rf = sys.argv[1:6]
gsh, wxh, wyh, dth = (int(x, 16) for x in (gs, wx, wy, dt))
# ~14920 CP-1610 cycles per frame. Title AUTOPLAY waits 40 frames.
title = 50 * 15000
play300 = 300 * 15000
# Honest win: no position pokes. Run title + ~6000 play frames.
pathlib.Path("tests/win_gen.txt").write_text(
    f"r {title}\n"
    f"r {900 * 15000}\nvs\n"
    f"r {900 * 15000}\nvs\n"
    f"r {500 * 15000}\nvs\n"
    f"r {800 * 15000}\n"
    f"m ${gsh:X} 1\n"
    f"m ${dth:X} 1\n"
    f"m ${wxh:X} 2\n"
    f"m ${wyh:X} 2\n"
    f"vs\nq\n"
)
pathlib.Path("tests/boot.txt").write_text(
    f"r 2500000\nm ${gsh:X} 1\nm $0200 20\nvs\nq\n"
)
pathlib.Path("tests/start.txt").write_text(
    f"r {title + 200 * 15000}\nm ${gsh:X} 1\nm ${wxh:X} 2\nvs\nq\n"
)
lines = [f"r {title}"]
for _ in range(12):
    lines += [f"r {play300}", f"m ${wxh:X} 2", f"m ${wyh:X} 2"]
lines += ["q"]
pathlib.Path("tests/trace.txt").write_text("\n".join(lines) + "\n")
print("wrote debugger scripts")
PY

run_script() {
  name="$1"
  rom="$2"
  script="$3"
  echo "=== $name ==="
  log="$OUT/$name.log"
  (cd "$BIN" && ./jzintv -d -a0 -r0 --script="$script" \
      --sym-file="$ROOT/build/lean60.sym" "$rom" >"$log" 2>&1) || true
  if grep -q "PC: \$0000" "$log"; then
    echo "FAIL $name: HALT at \$0000"
    fail=1
  fi
  grep -E "014E:|0148:|Wrote screen" "$log" | head -20 || true
}

echo "=== boot ==="
(cd "$BIN" && ./jzintv -d -a0 -r0 --script="$ROOT/tests/boot.txt" \
    --sym-file="$ROOT/build/lean60.sym" "$ROOT/build/lean60.bin" >"$OUT/boot.log" 2>&1) || true
if grep -q "PC: \$0000" "$OUT/boot.log"; then
  echo "FAIL boot: HALT at \$0000"
  fail=1
fi
grep -E "0148:|Wrote screen" "$OUT/boot.log" | head -8 || true

run_script start "$ROOT/build/lean60_auto.bin" "$ROOT/tests/start.txt"
run_script win "$ROOT/build/lean60_auto.bin" "$ROOT/tests/win_gen.txt"
run_script trace "$ROOT/build/lean60_auto.bin" "$ROOT/tests/trace.txt"

if grep -q "Wrote screen" "$OUT/boot.log" && ! grep -q "PC: \$0000" "$OUT/boot.log"; then
  echo "PASS boot: title"
else
  echo "FAIL boot"
  fail=1
fi
python3 - "$GS" "$DT" "$OUT/start.log" "$OUT/win.log" <<'PY'
import sys, re
gs, dt = (int(x, 16) for x in sys.argv[1:3])
start, win = open(sys.argv[3]).read(), open(sys.argv[4]).read()

def word_at(blob, addr):
    # jzintv dumps 8 words per line; pick the word for addr.
    for m in re.finditer(r"([0-9A-Fa-f]{4}):((?:\s+[0-9A-Fa-f]{4}\*?)+)", blob):
        base = int(m.group(1), 16)
        words = re.findall(r"([0-9A-Fa-f]{4})\*?", m.group(2))
        if base <= addr < base + len(words):
            return int(words[addr - base], 16)
    return None

sgs = word_at(start, gs)
wgs = word_at(win, gs)
wdt = word_at(win, dt)
print("start game_state", sgs, "win game_state", wgs, "deaths", wdt)
ok = True
if sgs not in (1, 2):
    print("WARN start: not in play")
if wgs != 2:
    print("FAIL win: game_state is not 2")
    ok = False
else:
    print("PASS win: game_state = 2")
if wdt not in (0, None):
    print("FAIL deaths != 0")
    ok = False
else:
    print("PASS deaths = 0")
sys.exit(0 if ok else 2)
PY
if [ $? -eq 2 ]; then fail=1; fi

python3 tools/compare_trace.py || fail=1

mv -f "$BIN"/shot_*.gif "$OUT"/ 2>/dev/null || true
ls -la "$OUT"
exit $fail
