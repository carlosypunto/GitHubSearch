#!/usr/bin/env bash
# Prints an xcodebuild destination ("id=<udid>") for the first available iPhone of the newest
# iOS runtime. The runner image may not ship the simulator used locally, so the name is not fixed.
set -euo pipefail

udid=$(xcrun simctl list devices available --json | jq -r '
  .devices
  | to_entries
  | map(select(.key | contains("SimRuntime.iOS")))
  | sort_by(.key | capture("iOS-(?<v>[0-9]+(-[0-9]+)*)").v | split("-") | map(tonumber))
  | reverse
  | map(.value[] | select(.name | startswith("iPhone")))
  | first
  | .udid')

if [ -z "$udid" ] || [ "$udid" = "null" ]; then
  echo "No available iPhone simulator" >&2
  exit 1
fi

echo "id=$udid"
