#!/bin/bash
# The simulator only records a frame when the screen changes, so a still
# screen is one long frame. Each recording is first resampled to a steady
# 30 fps and only then trimmed; seeking with -ss skipped the still parts.
# Cuts the App Store preview videos from the simulator recordings in raw/.
# Output: H.264 High@4.0, 30 fps, stereo AAC 256 kbps, sizes Apple accepts.
set -e
cd "$(dirname "$0")/.."
R=raw; C=raw/cap; OUT=previews
SCORE="media/demo/Sintel Trailer Score.flac"
ENC="-c:v libx264 -profile:v high -level:v 4.0 -pix_fmt yuv420p -r 30 -b:v 10M -maxrate 12M -bufsize 20M -c:a aac -b:a 256k -ar 48000 -ac 2 -movflags +faststart"

# iPhone 6.9": 886x1920. Recording is 1320x2868 -> 886x1925, crop 5 rows.
PV="fps=30,scale=886:1925,crop=886:1920,setsar=1"
ffmpeg -loglevel error -y \
  -i $R/rec-p1.mp4 -i $R/rec-p2.mp4 \
  -loop 1 -t 2.5 -i $R/p-library-dark.png -loop 1 -t 2.5 -i $R/p-library-warm.png \
  -i $C/p-1.png -i $C/p-2.png -i $C/p-3.png -i $C/p-4.png -ss 17 -t 24 -i "$SCORE" \
  -filter_complex "[0:v]$PV,trim=start=1.9:duration=14,setpts=PTS-STARTPTS[a];[1:v]$PV,trim=start=2.4:duration=5,setpts=PTS-STARTPTS[b];[2:v]$PV,trim=duration=2.5,setpts=PTS-STARTPTS[c];[3:v]$PV,trim=duration=2.5,setpts=PTS-STARTPTS[d];[a][b][c][d]concat=n=4:v=1:a=0[v0];\
[v0][4:v]overlay=0:1380:enable='between(t,0.2,2.4)'[v1];[v1][5:v]overlay=0:1380:enable='between(t,3.4,7.6)'[v2];\
[v2][6:v]overlay=0:1380:enable='between(t,15.2,18.8)'[v3];[v3][7:v]overlay=0:1380:enable='between(t,19.2,23.8)'[v];\
[8:a]afade=t=in:d=0.6,afade=t=out:st=22.8:d=1.2[au]" \
  -map "[v]" -map "[au]" -t 24 $ENC $OUT/iPhone-6.9-preview.mp4

# iPad 13": 1200x1600. Recording is 2064x2752 (same 3:4 shape).
IV="fps=30,scale=1200:1600,setsar=1"
ffmpeg -loglevel error -y \
  -loop 1 -t 2.5 -i $R/i-library-standard.png -i $R/rec-i1.mp4 -i $R/rec-i2.mp4 \
  -loop 1 -t 2.5 -i $R/i-library-dark.png -loop 1 -t 2.5 -i $R/i-library-warm.png \
  -i $C/i-1.png -i $C/i-2.png -i $C/i-3.png -i $C/i-4.png -ss 17 -t 23.5 -i "$SCORE" \
  -filter_complex "[0:v]$IV,trim=duration=2.5,setpts=PTS-STARTPTS[z];[1:v]$IV,trim=start=5:duration=11.5,setpts=PTS-STARTPTS[a];[2:v]$IV,trim=start=3.3:duration=4.5,setpts=PTS-STARTPTS[b];[3:v]$IV,trim=duration=2.5,setpts=PTS-STARTPTS[c];[4:v]$IV,trim=duration=2.5,setpts=PTS-STARTPTS[d];[z][a][b][c][d]concat=n=5:v=1:a=0[v0];\
[v0][5:v]overlay=0:1180:enable='between(t,0.2,2.4)'[v1];[v1][6:v]overlay=0:1180:enable='between(t,3.4,7.6)'[v2];\
[v2][7:v]overlay=0:1180:enable='between(t,14.7,18.3)'[v3];[v3][8:v]overlay=0:1180:enable='between(t,18.7,23.3)'[v];\
[9:a]afade=t=in:d=0.6,afade=t=out:st=22.3:d=1.2[au]" \
  -map "[v]" -map "[au]" -t 23.5 $ENC $OUT/iPad-13-preview.mp4
