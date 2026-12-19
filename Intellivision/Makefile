INTYVENDOR := vendor
INTYBASIC  := $(INTYVENDOR)/intybasic
AS1600     := $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin/as1600
JZINTV     := $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin/jzintv
BIN2ROM    := $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin/bin2rom
ROM        := build/lean60.bin
ASM        := build/lean60.asm
AUTOPLAY   ?= 0
DEBUG      ?= 0

.PHONY: all level flags run clean hello dist auto debug

all: level flags $(ROM)

level:
	python3 tools/extract_level.py

flags:
	mkdir -p build
	printf '\tCONST AUTOPLAY = $(AUTOPLAY)\n\tCONST DEBUG = $(DEBUG)\n' > build_flags.bas

$(ASM): main.bas gfx.bas music.bas player.bas objects.bas map.bas autoplay.bas level_data.bas level_const.bas constants.bas build_flags.bas intybasic_prologue.asm intybasic_epilogue.asm
	mkdir -p build
	$(INTYBASIC) --title "I NEED TO FIND LEAN" main.bas $(ASM) .

$(ROM): $(ASM)
	$(AS1600) -o $(ROM) -s build/lean60.sym -l build/lean60.lst $(ASM)

hello:
	mkdir -p build
	$(INTYBASIC) hello.bas build/hello.asm .
	$(AS1600) -o build/hello.bin build/hello.asm

auto:
	$(MAKE) AUTOPLAY=1 DEBUG=0 ROM=build/lean60_auto.bin ASM=build/lean60_auto.asm

debug:
	$(MAKE) AUTOPLAY=0 DEBUG=1 ROM=build/lean60_debug.bin ASM=build/lean60_debug.asm

run: $(ROM)
	@if [ ! -f $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin/exec.bin ]; then \
		echo "Place exec.bin and grom.bin in $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin/ (not redistributable)."; \
		echo "Then run: make run"; exit 1; \
	fi
	cd $(INTYVENDOR)/jzintv-20200712-osx-sdl2/bin && \
		DYLD_FRAMEWORK_PATH="$(CURDIR)/$(INTYVENDOR)/frameworks" ./jzintv -z1 ../../../$(ROM)

dist: all
	mkdir -p dist
	cp $(ROM) dist/lean60.bin
	cp build/lean60.cfg dist/lean60.cfg
	$(BIN2ROM) dist/lean60.bin

clean:
	rm -rf build
