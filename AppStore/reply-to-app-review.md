# Reply to App Review (guideline 5.6, received 2026-12-07)

Paste the text between the lines into the reply box on the rejection
message in App Store Connect (App Review section of the app). Send it
before or together with the new build. Written 2026-12-07; not yet sent.

---

Hello,

Thank you for the review. I'd like to resolve this, but the message does
not say which feature appeared to be hidden. ReWatch has no hidden
features, so could you tell me which feature or behaviour you saw? I will
remove or explain it straight away.

Some facts that may help:

1. ReWatch is a local media player. It opens video and audio files the
   user already has, from the Files app, and plays them. It has no
   account, no purchases, no ads, no analytics and no remote
   configuration. Nothing in it is switched on or off by a server, a
   date, a region or a review-time check, and it makes no network
   connections.

2. The complete source code is public, so everything the app does can be
   checked: https://github.com/BleuBirddy/ReWatch

3. My best guess at the cause. ReWatch is built on the open-source
   libraries mpv and FFmpeg. The prebuilt FFmpeg I used in build 1
   included parts ReWatch never used: network streaming (HTTP, HLS,
   RTSP, RTMP), encoders and file writers. If your tools saw that code
   and no matching feature in the app, I understand why it looked
   hidden. It was unused, not hidden, and the app's settings already
   blocked it, but I agree it should not have been in the app.

   In the new build I have removed it. FFmpeg is now compiled with
   networking disabled (the only protocol is local files), with no
   encoders, no file writers and no streaming-playlist readers, and the
   TLS libraries are gone. The app also no longer accepts .m3u playlist
   files. The exact build options are in the repository
   (Tools/ffmpeg/mpvkit-extra-formats.patch).

4. The only controls without a visible button are hardware-keyboard
   shortcuts in the player (Space, left/right arrows, Esc). They do the
   same as the on-screen play/pause, skip and close buttons. I have
   listed them, and every other feature, in the App Review notes.

If the concern is something else, please tell me what it is and I will
address it.

Thank you,
BleuBirddy

---

## Notes to self

- Apple named no feature, so point 3 is a guess, and the reply says so.
- "the app's settings already blocked it": true of the source since commit
  62a0c71 (2026-12-06 17:27). If build 1 was archived before that commit,
  web playlists could still stream in the build Apple reviewed; in that
  case delete the words "and the app's settings already blocked it".
- Measured on the Release iPhone build of 2026-12-07: FFmpeg protocols =
  file only; 0 encoders; 0 muxers; no GnuTLS/OpenSSL/Nettle symbols.
  MPVKit's prebuilt libmpv is unchanged and still contains option names
  such as ytdl, stream-record and rtsp-transport. ReWatch sets ytdl=no and
  load-scripts=no; streaming and recording have no FFmpeg code to run on.
