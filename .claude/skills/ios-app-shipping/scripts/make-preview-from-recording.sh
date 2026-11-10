#!/bin/sh
# Builds the App Store app preview (iPhone 886x1920, or iPad 1200x1600) from a screen
# recording made on a real device (Control Center > Screen Recording, then AirDrop the file).
# App Review rejected the earlier composed version (gradient, caption, rounded frame around
# the capture): a preview must be the app's screen full-frame, with at most narration or
# text overlays on top. This script only trims, scales, crops the odd pixels, re-encodes to
# Apple's spec and optionally swaps the audio for one of the app's music loops.
#
#   Tools/make-preview-from-recording.sh <recording> <out.mp4> <start s> [duration s (15-30, default 28)]
#
# Env: SLOT=iphone (default) | ipad; MUSIC=<file> replaces the recording's audio with that
# loop (normalized, faded); otherwise the recording's own audio is kept (loudness-normalized),
# and a silent stereo track is written when it has none. CAPTION="text" burns one line of
# text over the top of the first 4 s (Apple allows textual overlays).
set -e
IN=$1; OUT=$2; START=${3:?start seconds}; DUR=${4:-28}
ROOT=$(cd "$(dirname "$0")/.." && pwd)
case ${SLOT:-iphone} in iphone) W=886; H=1920;; ipad) W=1200; H=1600;; *) echo "SLOT=iphone|ipad"; exit 1;; esac
[ "$DUR" -ge 15 ] && [ "$DUR" -le 30 ] || { echo "duration must be 15-30 s"; exit 1; }

# Scale so the frame covers WxH, then crop the few pixels of aspect mismatch (never pad).
V="fps=30,scale=w='if(gt(a,$W/$H),-2,$W)':h='if(gt(a,$W/$H),$H,-2)',crop=$W:$H,format=yuv420p"
CAP=""   # caption: a transparent PNG from preview-caption.swift (this ffmpeg has no drawtext), overlaid for the first 4 s
if [ -n "$CAPTION" ]; then
  [ -x "$OUT.caption" ] || swiftc -O "$(dirname "$0")/preview-caption.swift" -o "$OUT.caption"
  "$OUT.caption" "$OUT.caption.png" $W $H "$CAPTION"
  CAP="-i $OUT.caption.png"; V="$V[base];[base][2:v]overlay=0:0:enable='lt(t,4)':format=auto,format=yuv420p"
fi
FADE=$(echo "$DUR - 2" | bc)
if [ -n "$MUSIC" ]; then
  ffmpeg -v error -y -i "$MUSIC" -af "loudnorm=I=-16:TP=-1.5:LRA=11,afade=t=in:st=0:d=1.5" -ac 2 -ar 48000 -c:a aac -b:a 256k "$OUT.music.m4a"
  ffmpeg -v error -y -ss "$START" -t "$DUR" -i "$IN" -i "$OUT.music.m4a" $CAP \
    -filter_complex "[0:v]$V[v];[1:a]afade=t=out:st=$FADE:d=2[a]" -map "[v]" -map "[a]" -t "$DUR" \
    -c:v libx264 -profile:v high -level 4.0 -b:v 11M -maxrate 12M -bufsize 24M -r 30 \
    -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart "$OUT"
  rm -f "$OUT.music.m4a" "$OUT.caption" "$OUT.caption.png"
elif ffprobe -v error -select_streams a -show_entries stream=codec_type -of csv=p=0 "$IN" | grep -q audio; then
  ffmpeg -v error -y -ss "$START" -t "$DUR" -i "$IN" -f lavfi -i anullsrc=r=48000:cl=stereo $CAP \
    -filter_complex "[0:v]$V[v];[0:a]loudnorm=I=-16:TP=-1.5:LRA=11,afade=t=out:st=$FADE:d=2[a]" -map "[v]" -map "[a]" -t "$DUR" \
    -c:v libx264 -profile:v high -level 4.0 -b:v 11M -maxrate 12M -bufsize 24M -r 30 \
    -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart "$OUT"
else
  ffmpeg -v error -y -ss "$START" -t "$DUR" -i "$IN" -f lavfi -i anullsrc=r=48000:cl=stereo $CAP \
    -filter_complex "[0:v]$V[v]" -map "[v]" -map 1:a -t "$DUR" \
    -c:v libx264 -profile:v high -level 4.0 -b:v 11M -maxrate 12M -bufsize 24M -r 30 \
    -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart "$OUT"
fi
rm -f "$OUT.caption" "$OUT.caption.png"
ffprobe -v error -show_entries stream=codec_name,profile,width,height,r_frame_rate,channels,sample_rate:format=duration,bit_rate -of compact "$OUT"
