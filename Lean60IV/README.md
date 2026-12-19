# Lean60 for Intellivision

Reach the cup before the countdown expires. Each death sends you back to the drop shaft with 60 counts. Like the supplied Unity scene, a count lasts 1.5 seconds. The result screen shows total active play time across attempts.

## Start playing

Use **dist/Lean60.rom** in FreeIntv. Use that same file or **dist/Lean60.bin** with **dist/Lean60.cfg** in jzIntv. Keep both files of the BIN/CFG pair together with matching names. Other loaders must support this cartridge's memory map. An emulator may require your own exec.bin and grom.bin. The package excludes firmware.

| Action | Intellivision | FreeIntv default RetroPad | jzIntv keyboard after F6 |
|---|---|---|---|
| Easy / Hard | Keypad 1 / 2 or upper / lower at title | Y / B | 1 / 2 |
| Move | Disc left / right | D-pad | Left / right arrows |
| Jump | Either upper side button only | Y | Right Shift |
| Attach or release, flap, shoot | Either lower side button | A or B | Right Alt or Right Control |
| Retry and count a death | Enter | R2 | Numeric keypad Enter |
| Return to title | Clear | L2 | Numeric keypad 0 |
| After victory | Release, then press any control | Release, then press | Release, then press |

Easy and Hard change the music as in the Unity project's mode selection. Both use the same course. Tap actions again for each new flap, shot or grapple change. Release the disc before using the keypad.

## Route

1. **Drop and climb.** Let the player fall down the center. Move right once clear of the shaft. Jump near the edge and alternate between the small platforms. Watch the vertical shot.
2. **Grapple.** Pick up the cyan hook. Swing right under each yellow ring. Just past each ring, tap a lower button to release. Keep moving right and tap again when the next ring is marked. The recorded run leaves about a quarter second between presses. Cross the fragile platform and the small posts to the upper portal.
3. **Fly left.** Jump the gap or use the spring. Pick up the green ship and tap a lower button to stay between the red spikes. Flight ends above the landing ledge. Continue left to the portal.
4. **Wind and descent.** Ride the wind right, taking off close to each edge. Jump high into the gap between the last two ledges. Fall through both fragile floors, steering left after the first. Jump back left across the small posts. Let the horizontal projectile pass overhead.
5. **Hisus.** Collect the gun and advance right until Hisus comes into view. Stand about seven tiles away, face right and tap to fire. The boss flashes red before firing. Jump incoming shots. When HP reaches zero, walk right to the cup.

Watch the full jzIntv runs on [NTSC](evidence/jz-ntsc.mp4) and [PAL](evidence/jz-pal.mp4). Both captures are silent. The [FreeIntv replay](evidence/Two-runs.mp4) includes sound. You can also [see the route](evidence/Route.png). The first run reaches the hook around 0:14, the ship section around 0:24, wind around 0:32 and the final area around 0:53.

## Build

Run `make` in Lean60IV. The local build uses IntyBASIC 1.5.1 and the jzIntv 20200712 macOS SDL2 SDK from the earlier project's vendor directory. Run `make V=/path/to/vendor` to point elsewhere. The vendor directory should contain intybasic, its prologue and epilogue ASM files, and jzintv-20200712-osx-sdl2/bin with as1600 and bin2rom. The supplied binaries require Rosetta on Apple Silicon.

The source package includes the generated world.bas. To build outside the Unity checkout, run `make -o world.bas V=/path/to/vendor`. To regenerate the map inside the checkout, run `python3 tools/world.py` then `make`. The generator reads ../Assets/Scenes/Level.unity and ../Assets/Prefabs. It packs vertical gaps between scenes, rounds geometry to cards and adjusts landings and ship clearance. The runtime and sprite art are in game.bas and tiles.bas.

## Reproduce the tests on this Mac

The tests use the original checkout's vendor paths, including firmware in the SDK bin directory and SDL2 in vendor/frameworks. Use Python 3, a C compiler and FFmpeg. The current workspace already has the core built. To set up a fresh copy, run these commands from Lean60IV.

```sh
git clone https://github.com/libretro/FreeIntv.git build/FreeIntv
git -C build/FreeIntv checkout 73d7dc863e0cadc798c0cdf110901dd0a0ed8c36
make -C build/FreeIntv
make test
make jz-test
make movie
```

The movie target uses about 3 GB of temporary storage. See [test results and limitations](TESTING.md).


Run `make jz-movies` for jzIntv captures and `make jz-timing` for the timing trials. Run these targets separately since they share scratch directories. They require the local jzIntv SDK and a Python environment with pseudo-terminal support. The test harness uses the CGC serial controller interface and the assembler listing and symbols generated with this exact build. To launch the game yourself from Lean60IV on this Mac, run the following with your own firmware in the SDK bin directory. Add `-P` before the game path for PAL.

```sh
J=../Intellivision/vendor/jzintv-20200712-osx-sdl2/bin
DYLD_FRAMEWORK_PATH="$PWD/../Intellivision/vendor/frameworks" "$J/jzintv" -m1 -e "$J/exec.bin" -g "$J/grom.bin" dist/Lean60.rom
```
