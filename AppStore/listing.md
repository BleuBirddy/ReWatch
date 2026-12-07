# ReWatch: App Store listing text

**Status: sent back by App Review on December 7, 2026; not yet resubmitted.**

- 2026-12-06: version 0.1.0 (build 1) submitted.
- 2026-12-07: rejected under guideline 5.6 (Developer Code of Conduct):
  "the app contains features that appear to have been intentionally hidden
  during the review process". Apple did not say which feature.
- What was changed in answer: FFmpeg rebuilt with no networking (only the
  `file` protocol), no encoders, no muxers and no HLS/DASH/RTSP readers;
  the TLS libraries are no longer in the app; `.m3u` playlists are no
  longer opened. The review notes below now list every feature. The reply
  to send Apple is in `reply-to-app-review.md`.
- Still to do: send the reply, upload a new build (build number 2), paste
  the new review notes, resubmit.

Paste these into App Store Connect. The character limits in brackets are
from memory, not checked against Apple's page today: App Store Connect
shows the real limit under each field as you type.

## Name [30]

ReWatch

## Subtitle [30]

Plays the files you have

## Promotional text [170]

Open a video or song and it plays, right where it is. MKV, MP4, FLAC, MP3 and dozens more. No account, no ads, no tracking.

## Description [4000]

ReWatch is a simple player for the video and music files you already have.

Open a file from Files, iCloud Drive or a USB drive and it starts playing from where it is. Nothing is uploaded, and nothing is copied unless you ask for it.

PLAYS WHAT OTHER PLAYERS WON'T
ReWatch is built on mpv, the open-source playback engine. It opens MKV, MP4, MOV, AVI, WebM, WMV, FLV and more for video, and FLAC, MP3, AAC, Opus, Ogg, WAV and more for audio.

PICKS UP WHERE YOU LEFT OFF
Close a film halfway and ReWatch remembers your place. Files you finish start from the beginning next time.

YOUR FILES STAY YOURS
Recents are shortcuts to your files, not copies. If you want a file to stay on your device, for example after unplugging a drive, Import keeps a copy in ReWatch.

MADE FOR FILMS WITH EXTRAS
Switch between audio tracks and subtitle tracks with one tap.

MUSIC TOO
Audio files keep playing when you lock the screen or switch apps.

THREE THEMES
ReWatch, Dark, and Warm, an amber theme with no blue light for late nights.

NO ACCOUNT. NO ADS. NO TRACKING.
ReWatch collects no data at all.

ReWatch is open source: github.com/BleuBirddy/ReWatch

Screenshots show "Big Buck Bunny" and "Sintel", (c) Blender Foundation, blender.org, used under Creative Commons Attribution 3.0.

## Keywords [100, comma separated, no spaces needed]

video player,mkv,flac,mp4,mpv,media player,music,subtitles,avi,webm,movie,offline,files,audio

## Category

Primary: Entertainment (matches the Mac category already set in the project)
Secondary: Music or Utilities, your call

## Copyright

2026 BleuBirddy

## Support URL

https://github.com/BleuBirddy/ReWatch

## Privacy

- Data collection: "Data Not Collected". This matches the app's privacy
  manifest (`ReWatch/Supporting/PrivacyInfo.xcprivacy`).
- Privacy Policy URL: https://bleubirddy.github.io/rewatch-privacy/
  (repo BleuBirddy/rewatch-privacy; the text is also in `PrivacyPolicy.md`
  here). The same link is in the app, on the info screen.

## Age rating

No objectionable content of its own. Answer the questionnaire as a plain
media player: it shows only the user's own files.

## Notes for App Review

ReWatch is a player for media files the user already has. It has no
account, no sign-in, no purchases, no ads, no analytics, and no remote
configuration: nothing in the app changes after review, and nothing is
switched on by date, region or server. The app makes no network
connections. Its media library (FFmpeg) is built with networking turned
off and can only read local files, so it cannot stream, and it is built
without encoders, so it cannot record or convert.

The full source code is public: https://github.com/BleuBirddy/ReWatch

EVERY FEATURE IN THE APP

Main screen (four buttons at the top):
1. Folder button (Open): pick a video or audio file from Files. It plays
   from where it is; nothing is copied.
2. Tray-and-arrow button (Import): copies a file into the app. It is then
   listed under "On This Device" and plays without the original.
3. Palette button: three colour themes (ReWatch, Dark, Warm).
4. Info button: privacy statement, a link to the privacy policy, and the
   open-source licences of the libraries used.

Lists on the main screen:
- "On This Device": imported files. Swipe left (or long-press) to delete
  one; the app asks first.
- "Recent": files opened before, as shortcuts (not copies). Swipe left
  (or long-press) to remove one from the list; the file itself is not
  touched. Swipe right (or long-press) for "Save to This Device", which
  imports that file.
- Files can also be opened from the Files app or the share sheet with
  "Open in ReWatch".

Player screen (tap the screen to show or hide the controls):
- Play/pause, back 10 seconds, forward 10 seconds, seek bar.
- Audio track button and subtitle track button: switch to the next track
  in files that have several.
- X closes the player. The position is saved, and the file resumes there
  next time. A file watched to the end starts from the beginning.
- Audio files keep playing with the screen locked (this is why the app
  declares the audio background mode).

Controls with no visible button (hardware keyboard and Mac only):
- Space: play/pause. Left/right arrows: back/forward 10 seconds.
  Esc: close the player.
These are the same actions as the on-screen buttons. They are wired to
invisible buttons only so that a keyboard can trigger them.

Mac: each file opens in its own window. File > Open (Cmd-O) and
File > Import (Shift-Cmd-I) do the same as the Open and Import buttons.
A file can also be dragged onto the window to play it.

That is the whole app. There are no other screens, gestures, settings,
URL schemes or developer menus in the App Store build.

TO TRY IT
1. Save any video or audio file to the Files app (an MP4 or MP3 is fine).
2. Open ReWatch, tap the folder button and pick the file. It plays.
3. Close it with the X. The file is now under Recent; open it again and
   it resumes where you stopped.

The films in the screenshots and previews are "Big Buck Bunny" and the
"Sintel" trailer, (c) Blender Foundation, licensed Creative Commons
Attribution 3.0 (peach.blender.org, durian.blender.org).

## What's in this folder

- `screenshots/iPhone-6.3/`: 1206x2622 portrait (5) and 2622x1206 landscape (2). This is the size App Store Connect's iPhone 6.1"/6.3" slot asks for; captured on the iPhone 18 Pro simulator.
- `screenshots/iPhone-6.9/`: 1320x2868 portrait (5) and 2868x1320 landscape (2) For the 6.9" slot.
- `screenshots/iPad-13/`: 2064x2752 (6)
- `screenshots/iPhone-Duo-inner/`: 2853x2007, the Duo's inner screen (6)
- `screenshots/Mac/`: 1280x800 (2)
- `previews/iPhone-6.9-preview.mp4`: 886x1920, 24 s
- `previews/iPad-13-preview.mp4`: 1200x1600, 23.5 s
- `previews/iPad-13-promo-landscape.mp4`: 1600x1200 landscape, 28.8 s. The promo cut: filmed on the iPad simulator, with captions, dissolves, the Sintel score and an end card. Built by `tools/make-promo.py` from the takes in `raw/promo`.
- `media/demo/`: the demo files shown, cut from the Blender originals in `media/dl-*`
- `tools/`, `seed-sim.sh`, `set-resume.sh`: how the shots and previews were made
- `raw/`: working captures and recordings; safe to delete
