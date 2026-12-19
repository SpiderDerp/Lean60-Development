I NEED TO FIND LEAN IN 60 SECONDS BEFORE I DIE OF CARDIAC ARREST
Intellivision port (stock hardware, no JLP)

FILES
  lean60.rom      Intellicart / LTO Flash / most emulators
  lean60.bin      raw ROM image (use with lean60.cfg)
  lean60.cfg      memory map for jzIntv / Nostalgia-style loaders

You must supply your own Mattel BIOS (not included):
  exec.bin   grom.bin

CONTROLS
  Disc / arrow keys     Move
  Top action / Shift    Jump (or flap in ship mode)
  Lower actions / Alt   Power-up: grapple, gun, or ship flap
  Keypad 1              Easy (title) — original Easy soundtrack replaced with PSG
  Keypad 2              Hard (title) — different PSG loop
  Keypad any            Restart from win screen

jzIntv
  Put exec.bin and grom.bin next to jzintv, then:
    jzintv lean60.rom
    jzintv lean60.bin
  Keyboard: arrows move, shift jump, alt/ctrl side buttons, 1/2 on the
  right controller start Easy/Hard.

Nostalgia
  File → Open ROM → lean60.rom (or .bin with the included .cfg)

FreeIntv / RetroArch
  Load Core: Intellivision (FreeIntv). Load Content: lean60.rom
  Set BIOS directory so exec.bin and grom.bin are found.

LTO Flash / flash carts
  Copy lean60.rom to the cart. Stock Intellivision, no JLP RAM required.

GOAL
  You have 60 seconds (clock ticks once per 90 frames, matching Unity's
  1.5x slowdown). Find the lean cup before the timer kills you. Death
  resets the stage. Portals, wind, bounce pads, flyers, spawners,
  breakable floors, spikes, fire, grapple, ship, gun, and the 20-HP
  boss are in the real Level.unity map. Boss HP appears after you take
  the C portal. Touching the cup wins; you do not have to finish the
  boss. A spawn-to-cup controller TAS is verified on the autoplay ROM.
