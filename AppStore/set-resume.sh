#!/bin/bash
# Makes a demo file open paused at a chosen moment, by writing the resume
# ("watch later") file mpv would have written itself. mpv names that file
# with the MD5 of the media file's name.
# Usage: set-resume.sh <simulator udid> "<file name>" <seconds> [yes|no paused]
UDID="$1"; NAME="$2"; AT="$3"; PAUSED="${4:-yes}"
DATA="$(xcrun simctl get_app_container "$UDID" dev.jey.rewatch data)"
W="$DATA/Library/Application Support/watch_later"
mkdir -p "$W"
HASH="$(printf "%s" "$NAME" | md5 | tr a-z A-Z)"
printf "start=%s\npause=%s\n" "$AT" "$PAUSED" > "$W/$HASH"
