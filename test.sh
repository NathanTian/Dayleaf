#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
cp Assets/*.json "$tmp/"
xcrun swiftc -swift-version 5 Sources/{Agenda,Almanac,Records}.swift Tests/Checks.swift -o "$tmp/Checks"
for zone in Asia/Singapore Asia/Shanghai America/Los_Angeles Europe/London; do
   TZ="$zone" "$tmp/Checks"
done
