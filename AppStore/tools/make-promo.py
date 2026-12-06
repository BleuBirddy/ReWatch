#!/usr/bin/env python3
"""Builds the iPad promo preview (1600x1200, landscape) from the simulator
takes in raw/promo. Every scene is real app footage; the only additions are
captions, dissolves between scenes, music, and the end card.

Run from anywhere:  python3 AppStore/tools/make-promo.py
"""
import os, subprocess

os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
P, G = "raw/promo", "raw/promo/g"
X = 0.35  # length of each dissolve, seconds

# (take, start, length, caption number or None). Times are seconds into the
# take, found with ffmpeg's scene detection (see the session notes).
scenes = [
    ("A", 2.4, 5.8, 1),    # library, tap Sintel, the player opens
    ("A", 8.6, 4.0, 2),    # the dragon flight
    ("B", 2.5, 3.5, 3),    # tap Big Buck Bunny: opens paused where it was left
    ("B", 20.6, 6.4, 4),   # drag the seek bar, press play
    ("C", 3.0, 3.6, 5),    # the audio player
    ("C", 24.9, 2.1, 6),   # theme menu: Dark
    ("C", 33.5, 2.8, 6),   # theme menu: Warm (take ends at 35.1; last frame held)
    ("end", 0, 3.0, None), # end card
]

inputs, filters = [], []
for take in ("A", "B", "C"):
    inputs += ["-i", f"{P}/{take}.mp4"]
inputs += ["-loop", "1", "-t", "4", "-i", f"{G}/end.png"]
src = {"A": 0, "B": 1, "C": 2, "end": 3}
# A take used twice has to be split before each use.
uses = {}
for take, *_ in scenes:
    uses[take] = uses.get(take, 0) + 1
for take, n in uses.items():
    # The simulator records a frame only when the screen changes; fps=30
    # first turns that into a steady 30 fps so trims land where expected.
    outs = "".join(f"[{take}{i}]" for i in range(n))
    filters.append(f"[{src[take]}:v]fps=30,scale=1600:1200,setsar=1,format=yuv420p,split={n}{outs}")

seen, starts, t = {}, [], 0.0
for i, (take, start, length, _) in enumerate(scenes):
    k = seen.get(take, 0); seen[take] = k + 1
    # tpad holds the last frame if a take ends before the scene does.
    filters.append(f"[{take}{k}]trim=start={start}:duration={length},setpts=PTS-STARTPTS,"
                   f"tpad=stop_mode=clone:stop_duration=2,trim=duration={length},setpts=PTS-STARTPTS[s{i}]")
    starts.append(t)
    t += length - (X if i < len(scenes) - 1 else 0)
total = t

prev = "s0"
for i in range(1, len(scenes)):
    offset = starts[i]
    filters.append(f"[{prev}][s{i}]xfade=transition=fade:duration={X}:offset={offset:.3f}[x{i}]")
    prev = f"x{i}"

# Captions fade in and out. A caption shared by two scenes stays up across both.
spans = {}
for i, (_, _, length, cap) in enumerate(scenes):
    if cap is None: continue
    a, b = starts[i] + 0.45, starts[i] + length - 0.25
    spans[cap] = (min(spans[cap][0], a), max(spans[cap][1], b)) if cap in spans else (a, b)
n_in = 4
for cap, (a, b) in sorted(spans.items()):
    inputs += ["-loop", "1", "-t", f"{total:.3f}", "-i", f"{G}/c{cap}.png"]
    filters.append(f"[{n_in}:v]format=rgba,fade=t=in:st={a:.2f}:d=0.3:alpha=1,fade=t=out:st={b-0.3:.2f}:d=0.3:alpha=1[c{cap}]")
    filters.append(f"[{prev}][c{cap}]overlay=0:0:enable='between(t,{a:.2f},{b:.2f})'[o{cap}]")
    prev = f"o{cap}"; n_in += 1
filters.append(f"[{prev}]fade=t=in:st=0:d=0.4,fade=t=out:st={total-0.5:.2f}:d=0.5[v]")

# Music: the Sintel trailer score (Blender Foundation, CC BY 3.0).
inputs += ["-ss", "13", "-t", f"{total:.3f}", "-i", "media/demo/Sintel Trailer Score.flac"]
filters.append(f"[{n_in}:a]afade=t=in:d=0.8,afade=t=out:st={total-1.6:.2f}:d=1.6[a]")

out = "previews/iPad-13-promo-landscape.mp4"
cmd = ["ffmpeg", "-loglevel", "error", "-y", *inputs, "-filter_complex", ";".join(filters),
       "-map", "[v]", "-map", "[a]", "-t", f"{total:.3f}",
       "-c:v", "libx264", "-profile:v", "high", "-level:v", "4.0", "-pix_fmt", "yuv420p", "-r", "30",
       "-b:v", "10M", "-maxrate", "12M", "-bufsize", "20M", "-preset", "slow",
       "-c:a", "aac", "-b:a", "256k", "-ar", "48000", "-ac", "2", "-movflags", "+faststart", out]
subprocess.run(cmd, check=True)
print(out, f"{total:.2f}s", "scene starts:", [round(s, 2) for s in starts])
