#!/bin/bash
# Opens the built app and checks on screenshots that the Finder icon follows the schedule: it gets sad, smiles
# outside working hours, gets sad again, and smiles when the app quits. Needs a visible Dock and permission to
# take screenshots. Changes the settings of Sad Finder on this Mac.
set -euo pipefail
cd "$(dirname "$0")/.."
app=io.github.mikhailoval.sad-finder
shots=${1:-shots}
mkdir -p "$shots"
swiftc -O Tests/CompareDock.swift -o "$shots/compare"

screencapture -x "$shots/before.png"
defaults write $app mode jobSearch
open dist/sad-finder.app
sleep 10
screencapture -x "$shots/sad.png"

# Working hours that start in two hours, so it is not working time now, whatever the day.
now=$((10#$(date +%H) * 60 + 10#$(date +%M)))
defaults write $app workStart -int $(((now + 120) % 1440))
defaults write $app workEnd -int $(((now + 180) % 1440))
defaults write $app mode workingHours
sleep 10
screencapture -x "$shots/after-work.png"

defaults write $app mode jobSearch
sleep 10
screencapture -x "$shots/sad-again.png"

osascript -e "tell application id \"$app\" to quit"
sleep 3
screencapture -x "$shots/after.png"

"$shots/compare" "$shots/before.png" "$shots/sad.png" different
"$shots/compare" "$shots/before.png" "$shots/after-work.png" same
"$shots/compare" "$shots/before.png" "$shots/sad-again.png" different
"$shots/compare" "$shots/before.png" "$shots/after.png" same
