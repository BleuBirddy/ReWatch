# ReWatch: App Store listing text

**Status: submitted for App Review on December 6, 2026** (version 0.1.0).
Waiting on Apple. If they ask for changes, note what they said and what was
changed here.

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

ReWatch plays media files the user already has. It has no account, no
sign-in, no purchases and no network features of its own.

To try it:
1. Save any video or audio file to the Files app (an MP4 or MP3 is fine).
2. Open ReWatch and tap the folder button (Open), then pick the file.
   It starts playing. Tap the screen to show or hide the controls.
3. Close the player with the X. The file is now listed under Recent.
4. The tray-and-arrow button (Import) keeps a copy in the app, listed
   under On This Device.
5. The palette button switches between three colour themes.
6. The info button shows the open-source licences of the libraries used.

Background audio: the app declares the audio background mode so music
files keep playing when the screen locks.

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
