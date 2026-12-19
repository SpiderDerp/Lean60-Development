V ?= ../Intellivision/vendor
SDK = $(V)/jzintv-20200712-osx-sdl2/bin
all: dist/Lean60.rom
dist/Lean60.rom: game.bas world.bas tiles.bas Makefile
	mkdir -p build dist
	$(V)/intybasic --title "LEAN60" game.bas build/game.asm $(V)
	$(SDK)/as1600 -o dist/Lean60.bin -s build/game.sym -l build/game.lst build/game.asm
	$(SDK)/bin2rom dist/Lean60.bin
world.bas: tools/world.py ../Assets/Scenes/Level.unity
	python3 tools/world.py

.PHONY: all test movie
CORE = build/FreeIntv
build/pad.dylib: tools/pad.c $(CORE)/freeintv_libretro.dylib
	$(CC) -dynamiclib -I$(CORE)/src/deps/libretro-common/include $^ -o $@

test: all build/pad.dylib
	sh tools/boot.sh
	python3 tools/replay.py twice
	python3 tools/replay.py hard
	python3 tools/replay.py retry
	python3 tools/replay.py keypad
	for branch in spring flight wind return boss drop; do python3 tools/branches.py $$branch || exit 1; done

movie: all build/pad.dylib
	mkdir -p evidence
	python3 tools/replay.py movie twice
	ffmpeg -y -loglevel error -f rawvideo -pixel_format bgra -video_size 352x224 -framerate 60 -i build/run.bgra -f s16le -ar 44100 -ac 1 -i build/run.pcm -vf "scale=704:448:flags=neighbor" -af volume=10dB -c:v libx264 -crf 17 -preset veryfast -pix_fmt yuv420p -c:a aac -movflags +faststart evidence/Two-runs.mp4

.PHONY: jz-test jz-movies jz-timing
jz-test: all
	python3 tools/jz.py ntsc
	python3 tools/jz.py pal hard
jz-movies: all
	sh tools/record-jz.sh
jz-timing: all
	python3 tools/timing.py ntsc >evidence/ntsc.csv
	python3 tools/timing.py pal >evidence/pal.csv
