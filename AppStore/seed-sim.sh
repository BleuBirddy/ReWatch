#!/bin/bash
# Installs the debug build on a simulator and fills it with the demo media
# for App Store screenshots:
#   On This Device: Big Buck Bunny.mp4, Big Buck Bunny Soundtrack.mp3
#   Recent:         Sintel Trailer.mkv, Sintel Trailer Score.flac
# Usage: seed-sim.sh <simulator udid>
set -e
UDID="$1"
HERE="$(cd "$(dirname "$0")" && pwd)"
APP="$HERE/../build/DD/Build/Products/Debug-iphonesimulator/ReWatch.app"
DEMO="$HERE/media/demo"
BID=dev.jey.rewatch

xcrun simctl terminate "$UDID" $BID 2>/dev/null || true
xcrun simctl install "$UDID" "$APP"
# The data folder's path changes on install, so look it up afterwards.
DATA="$(xcrun simctl get_app_container "$UDID" $BID data)"
mkdir -p "$DATA/Documents" "$DATA/tmp/demo"
cp "$DEMO/Big Buck Bunny.mp4" "$DEMO/Big Buck Bunny Soundtrack.mp3" "$DATA/Documents/"
cp "$DEMO/Sintel Trailer.mkv" "$DEMO/Sintel Trailer Score.flac" "$DATA/tmp/demo/"

# Open the two "Recent" files once each through the debug autoplay hook so
# they land in Recents, then leave the app on its library screen.
for f in "Sintel Trailer Score.flac" "Sintel Trailer.mkv"; do
  SIMCTL_CHILD_REWATCH_AUTOPLAY="$DATA/tmp/demo/$f" xcrun simctl launch "$UDID" $BID >/dev/null
  sleep 5
  xcrun simctl terminate "$UDID" $BID
  sleep 1
done
xcrun simctl launch "$UDID" $BID >/dev/null
echo "$DATA"
