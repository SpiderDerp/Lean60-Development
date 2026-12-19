#!/bin/sh
# jzIntv IMV has no audio. The SDK's converter assumes 60 Hz for both regions.
set -eu
SDK=../Intellivision/vendor/jzintv-20200712-osx-sdl2/bin
mkdir -p evidence
for region in ntsc pal; do
    dir=build/play-$region
    hz=60
    mode=easy
    if [ "$region" = pal ]; then hz=50; mode=hard; fi
    python3 tools/jz.py "$region" movie "$mode" > "evidence/jz-$region.txt"
    imv=$(sed -n "s/.*Started movie file '\([^']*\)'.*/\1/p" "$dir/run.log" | head -1)
    test -f "$dir/$imv"
    "$SDK/imvtogif" -s -d1 -D0 "$dir/$imv" "$dir/game.gif" > "$dir/convert.log" 2>&1
    ffmpeg -loglevel error -y -min_delay 1 -i "$dir/game.gif" \
      -vf "setpts=PTS*60/$hz,fps=$hz,scale=640:400:flags=neighbor" \
      -c:v libx264 -crf 16 -pix_fmt yuv420p -preset veryfast -movflags +faststart "evidence/jz-$region.mp4"
    grep -E 'Total frames|Movie recording is now off' "$dir/run.log" >>"evidence/jz-$region.txt"
    cat "evidence/jz-$region.txt"
done
