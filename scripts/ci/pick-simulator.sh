#!/usr/bin/env bash

# Prints an xcodebuild destination ("id=<udid>") for the same simulator used locally,
# creating it if the runner image doesn't ship it. Override with SIMULATOR_NAME / SIMULATOR_OS.

set -euo pipefail

name="${SIMULATOR_NAME:-iPhone 18 Pro}"
os="${SIMULATOR_OS:-27.2}"
runtime="com.apple.CoreSimulator.SimRuntime.iOS-${os//./-}"

udid=$(xcrun simctl list devices available --json | jq -r --arg rt "$runtime" --arg name "$name" '
  (.devices[$rt] // []) | map(select(.name == $name)) | first | .udid // empty')

if [ -z "$udid" ]; then
  device_type=$(xcrun simctl list devicetypes --json | jq -r --arg name "$name" '
    .devicetypes[] | select(.name == $name) | .identifier' | head -1)
  if [ -z "$device_type" ] || ! xcrun simctl list runtimes --json \
      | jq -e --arg rt "$runtime" '.runtimes[] | select(.identifier == $rt and .isAvailable)' >/dev/null; then
    echo "Simulator \"$name\" with iOS $os is not available on this runner" >&2
    exit 1
  fi
  udid=$(xcrun simctl create "$name" "$device_type" "$runtime")
fi

echo "Using $name (iOS $os): $udid" >&2
echo "id=$udid"
