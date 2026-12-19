#!/bin/sh
set -eu
J="$PWD/../Intellivision/vendor/jzintv-20200712-osx-sdl2/bin"
export SDL_VIDEODRIVER=dummy SDL_AUDIODRIVER=dummy
export DYLD_FRAMEWORK_PATH="$J/../../frameworks"
for ext in bin rom; do
 for pal in ntsc pal; do
  flag=""
  if [ "$pal" = pal ]; then flag=-P; fi
  dest="build/jz/$ext-$pal"
  mkdir -p "$dest"
  (cd "$dest"
   printf 'r 1200000\nm $0200 40\nvs\nq\n' >boot.txt
   "$J/jzintv" -e "$J/exec.bin" -g "$J/grom.bin" $flag -d -a0 -r0 --script=boot.txt ../../../dist/Lean60.$ext >log 2>&1 || grep -q "Exited on user request" log
   grep -q '014F  0007  0177' log
   grep 'Wrote screen' log)
 done
done
