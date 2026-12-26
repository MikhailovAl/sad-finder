#!/bin/bash
# Opens the built app, checks on screenshots that the Finder icon changes, then quits the app and checks that
# the original icon is back. Needs a visible Dock and permission to take screenshots.
set -euo pipefail
cd "$(dirname "$0")/.."
shots=${1:-shots}
mkdir -p "$shots"
swiftc -O Tests/CompareDock.swift -o "$shots/compare"

screencapture -x "$shots/before.png"
open dist/sad-finder.app
sleep 10
screencapture -x "$shots/sad.png"
osascript -e 'tell application id "io.github.mikhailoval.sad-finder" to quit'
sleep 3
screencapture -x "$shots/after.png"

"$shots/compare" "$shots/before.png" "$shots/sad.png" different
"$shots/compare" "$shots/before.png" "$shots/after.png" same
