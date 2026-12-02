#!/usr/bin/env bash
# Take the fixed screenshot set (docs/evidence/screenshots/README.md) for the current checkout.
# usage: bash scripts/screenshots.sh <out-dir> [langs (default "ja en")] [appearances (default "light dark")]
# Needs ios/Config/Secrets.xcconfig. Simulator: iPhone 17 / iOS 27.2.
# CONFIG=Release hides the debug footer (build and fetch time); default Debug.
set -euo pipefail
OUT=${1:?usage: screenshots.sh <out-dir> [langs] [appearances]}
LANGS=${2:-ja en}
LOOKS=${3:-light dark}
BUNDLE=com.example.ServiceAnnouncement
CONFIG=${CONFIG:-Debug}
DD=$(mktemp -d)

UDID=$(xcrun simctl list devices available -j | python3 -I -c '
import json, sys
d = json.load(sys.stdin)["devices"]
print(next(x["udid"] for k, v in d.items() if k.endswith("iOS-27-2") for x in v if x["name"] == "iPhone 17"))')

xcodebuild -project ios/ServiceAnnouncement.xcodeproj -scheme ServiceAnnouncement \
  -destination "id=$UDID" -configuration "$CONFIG" CODE_SIGNING_ALLOWED=NO -derivedDataPath "$DD" build -quiet
xcrun simctl boot "$UDID" 2>/dev/null || true
xcrun simctl bootstatus "$UDID" >/dev/null
xcrun simctl status_bar "$UDID" override --time 9:41 --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4
xcrun simctl install "$UDID" "$DD/Build/Products/$CONFIG-iphonesimulator/ServiceAnnouncement.app"

mkdir -p "$OUT"
for look in $LOOKS; do
  xcrun simctl ui "$UDID" appearance "$look"
  for lang in $LANGS; do
    xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
    xcrun simctl launch "$UDID" "$BUNDLE" -AppleLanguages "($lang)" -AppleLocale "${lang}_JP" >/dev/null
    sleep 6  # ponytail: fixed wait for the network fetch; raise it if a shot shows the empty list
    xcrun simctl io "$UDID" screenshot "$OUT/list-$lang-$look.png" >/dev/null 2>&1
    echo "$OUT/list-$lang-$look.png"
  done
done
echo "$CONFIG / commit $(git rev-parse --short HEAD) / $(date '+%Y-%m-%d %H:%M %Z')"
