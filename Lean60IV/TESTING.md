# Release checks

The release uses IntyBASIC map 2 with static ROM banks. The BIN file relies on the accompanying CFG for placement, including the region starting at $C040. Prefer the self-describing ROM when a frontend ignores CFG files.

| System | Image | Result |
|---|---|---|
| FreeIntv 73d7dc8, macOS, 60 Hz | ROM | Easy from cold boot, replay into Hard, and a separate Hard cold boot all reached victory. Each run finished in 75 seconds with zero deaths and 10 counts remaining. |
| FreeIntv, same core | ROM | Passed projectile death and respawn, disc up and diagonal without jumping, upper jump, both lower buttons across runs, timeout, Enter retry, Clear, keypad 1 and replay. |
| jzIntv 20200712 SDL2 | ROM and BIN/CFG | All four NTSC and PAL boot tests reached the title. Verified title cards in display memory and captured screens. The full ROM results follow below. BIN/CFG was boot-tested only. |
| Original console and flash cartridges, FPGA cores, other emulator builds | Both formats | Untested. No hardware compatibility claim. |

## jzIntv full playthroughs

| Mode | Outcome | Recording |
|---|---|---|
| NTSC, Easy, lower left action | 1:15, zero deaths, 10 counts left, boss HP 0 | [NTSC video](evidence/jz-ntsc.mp4) · [final state](evidence/jz-ntsc.txt) |
| PAL, Hard, lower right action | 1:15, zero deaths, 10 counts left, boss HP 0 | [PAL video](evidence/jz-pal.mp4) · [final state](evidence/jz-pal.txt) |

Each video starts at boot. The jzIntv movie recorder is silent. The SDK converts IMV files assuming 60 Hz, so the PAL video uses a 60/50 time correction. The encoded frame counts match the emulator's 4,890 NTSC and 4,055 PAL frames. These recordings include title and victory screens.

The Python harness emulates one external Classic Game Controller adapter on a pseudo-terminal. It answers the emulator's serial polls with disc and side-button states. It pauses at the ROM's controller read to synchronize a predetermined input stream, and stops at death or victory to check the result. It never writes game memory or selects actions from live position data. These are scripted controller tests, not real-time human sessions. A human's reaction time, fatigue and experience with the physical disc are still untested.

## Timing trials

All 63 cases per region started at boot. The two regions agreed on the result and simulation step of each trial. A displayed count occasionally differed by one at a failure near a timer boundary. See [NTSC data](evidence/ntsc.csv) and [PAL data](evidence/pal.csv).

| Input change | NTSC wins | PAL wins |
|---|---|---|
| Hold each action for 3, 4 or 5 logic steps | 3/3 | 3/3 |
| Vary every action onset by up to 1 step | 12/12 | 12/12 |
| Vary every action onset by up to 2 steps | 8/12 | 8/12 |
| Vary every action onset by up to 3 steps | 0/12 | 0/12 |
| Release the disc 2 or 3 steps early or late at one of six stops | 15/24 | 15/24 |

A step averages 33 ms. Jitter trials use seeded, independent changes to jumps and lower-button presses, with 3-step holds and fixed steering. Disc trials vary a single stop and keep later controls fixed. The replay cannot correct a mistake by sight. These results measure sensitivity along one route and do not estimate human win rates.

The prior winning route used 1-step taps and sometimes left only 3 steps from grapple release to the next catch. The new route holds actions for 4 steps, with 8 and 9 steps between successive grapple releases and catches. The updated build marks the next ring, buffers early jump and fire presses, gives a pixel more support at platform edges, and reduces camera reversals on the stairs. It also looks ahead during flight, catches the visible edge of the wind portal and keeps a held left direction from immediately walking off its exit. The staircase bolt ignores more of its transparent border. The full restart, 60 counts, 32 boss hits, narrow jumps and lethal spikes remain.

## FreeIntv evidence and method

The [continuous recording](evidence/Two-runs.mp4) begins at boot and includes both victories. Frames come from the FreeIntv video callback. The encode doubles pixels and raises audio by 10 dB. It contains 9,779 frames at 60 Hz. The second run uses the other lower button. [Test output](evidence/tests.txt) and [file checksums](evidence/SHA256SUMS) identify this release.

The separate route finder in tools/test.py reads position, contacts and mode from the emulator to choose controller inputs. It writes a run-length encoded log in tools/route.txt. Each line gives a frame count and held buttons. A dash means released, l/r are disc directions, j jumps, and a or b uses a lower side button.

The verification player in tools/replay.py sends that fixed log to the normal libretro joypad callback without consulting game state for decisions. It reads the final state after playback to check the win. No ROM autoplay, state writes, debug jumps or saved games are used. The recording demonstrates a controller route. Human playtesting on a physical disc remains outstanding.

## Fidelity and limits

The live web check covered the menu, opening movement, jump, camera and first obstacles. Later sections follow the supplied Unity scene and scripts. No complete browser run or reference video was captured. The web counter ran slowly in the browser, so the timer follows the scene's configured 1.5 seconds per count.

The port uses card scrolling, discrete movement, forgiving ledge contacts and a timed jump buffer. Grappling uses three anchors with an approximate arc. Portals advance through packed sections. The lower D portal is a spike trap. Ship passages have extra clearance. The port reduces the number of simultaneous flyers and projectiles and simplifies boss volleys. Easy and Hard use original sound-chip arrangements. Pixel art and a sparse wave background replace photos and the live music visualizer. The game omits touch controls and screen shake.

The fixed route covers the main course, three hook swings, ship, wind, breaking floors, gun, all 32 boss hits and the cup. It jumps over the spring and avoids the trap. Separate runs in tools/branches.py triggered the spring, the lower portal trap, and deaths during flight, the wind crossing, the return crossing and the boss battle. After each death the tests checked for the opening platform, full boss health, no powers and a fresh timer. Other alternate routes remain unverified.
