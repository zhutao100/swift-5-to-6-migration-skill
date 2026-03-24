#!/usr/bin/env bash
set -euo pipefail

echo "== Host =="
date
uname -a || true
echo

echo "== Xcode =="
if command -v xcodebuild >/dev/null 2>&1; then
  xcodebuild -version || true
else
  echo "xcodebuild not found"
fi
echo

echo "== Swift (default toolchain) =="
if command -v swift >/dev/null 2>&1; then
  swift --version || true
else
  echo "swift not found"
fi
echo

echo "== Swift (xcrun) =="
if command -v xcrun >/dev/null 2>&1; then
  xcrun --find swiftc || true
  xcrun swift --version || true
else
  echo "xcrun not found"
fi
