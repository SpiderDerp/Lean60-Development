# I Need to Find Lean in 60 Seconds Before I Die of Cardiac Arrest

Intellivision port of *I Need to Find Lean in 60 Seconds Before I Die of Cardiac Arrest* (shorthand: Lean60). 60-second death-reset loop, level from Unity `Level.unity`, grapple / ship / gun, hazards, boss, and win screen.

## Build

```bash
cd Intellivision
make          # → build/lean60.bin
make hello    # smoke-test ROM
```

Toolchain lives under `vendor/` (IntyBASIC 1.5.1 + jzIntv SDK). First-time setup on this machine:

1. Download [IntyBASIC](https://github.com/nanochess/IntyBASIC/releases) into `vendor/`
2. Download [jzIntv macOS SDL2](http://spatula-city.org/~im14u2c/intv/dl/jzintv-20200712-osx-sdl2.zip) into `vendor/jzintv-20200712-osx-sdl2/`
3. Symlinks `intybasic_prologue.asm` and `intybasic_epilogue.asm` point at `vendor/` (already in repo)

## Run

jzIntv needs Mattel BIOS files (not redistributable):

- `vendor/jzintv-20200712-osx-sdl2/bin/exec.bin`
- `vendor/jzintv-20200712-osx-sdl2/bin/grom.bin`

Then:

```bash
make run
```

On Apple Silicon, Rosetta 2 is required for the x86 jzIntv binary. `make run` sets `DYLD_FRAMEWORK_PATH` to `vendor/frameworks/SDL2.framework` (official SDL2, not Homebrew’s dylib).

## Controls

| Input | Action |
|--------|--------|
| Disc L/R | Move |
| Top buttons / Up | Jump |
| Side buttons | Power-up (grapple / flap / shoot) |
| Keypad 1 / 2 | Easy / Hard music on title |
| Keypad | Return to title after win |

## Level data

`tools/extract_level.py` rasterizes `Assets/Scenes/Level.unity` (107×180 tiles, packed 2 per word) plus typed objects. `make dist` writes `dist/lean60.rom`, `lean60.bin`, and `lean60.cfg` for emulators and flash carts.

## Autoplay

`make auto` builds `build/lean60_auto.bin` with a closed-loop ship TAS from spawn through portals A, B, and C to the lean cup. It uses disc + jump only (no position pokes). jzIntv proves `game_state = 2` with 0 deaths in `tests/run.sh`. The gift ROM (`make` / `make dist`) is human-playable and does not auto-clear.

## Cut vs Unity

- Licensed MP3s are not in the ROM; Easy/Hard use original 3-channel PSG loops
- Physics is 8.8 fixed-point at 60 Hz. Jump and gravity are slightly eased vs Unity so 8px tiles still clear the 1.8-unit stairs after rasterizing
- 1-tile step fills are added between nearby solids so those stairs are actually climbable
- Grapple is four tile raycasts plus a rope-length constraint (integer sqrt), not a Unity DistanceJoint
- 8 MOBs: player, rope, 4 shots, flyer, boss
- Music visualizer, touch UI, and screen shake omitted
- `make debug` shows tile X/Y on the HUD and keypad 3–8 warps to section starts (not in the gift ROM)