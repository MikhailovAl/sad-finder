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

# Takes screenshots until the icon is as expected, for up to 20 seconds.
expect() {
  local name=$1 expected=$2
  for _ in {1..20}; do
    screencapture -x "$shots/$name.png"
    if "$shots/compare" "$shots/before.png" "$shots/$name.png" "$expected" >/dev/null; then
      echo "ok   $name"
      return
    fi
    sleep 1
  done
  echo "FAIL $name"
  exit 1
}

screencapture -x "$shots/before.png"
defaults write $app mode jobSearch
open dist/sad-finder.app
expect sad different

# Working hours that start in two hours, so it is not working time now, whatever the day.
now=$((10#$(date +%H) * 60 + 10#$(date +%M)))
defaults write $app workStart -int $(((now + 120) % 1440))
defaults write $app workEnd -int $(((now + 180) % 1440))
defaults write $app mode workingHours
expect after-work same

defaults write $app mode jobSearch
expect sad-again different

osascript -e "tell application id \"$app\" to quit"
expect after same
