#!/usr/bin/env bash
set -euo pipefail

root="${1:-.}"

echo "Scanning: ${root}"
echo

# Heuristic search: this is not a linter; it is a quick “where to look first” tool.
patterns=(
  "nonisolated\(unsafe\)"
  "@unchecked\s+Sendable"
  "\bSendable\b"
  "@MainActor"
  "\bactor\b"
  "DispatchQueue\."
  "OperationQueue"
  "NotificationCenter\."
  "\bstatic\s+var\b"
  "\bvar\s+shared\b"
  "Task\.detached"
  "withCheckedContinuation"
  "withCheckedThrowingContinuation"
)

for p in "${patterns[@]}"; do
  echo "== Pattern: ${p}"
  rg -n --no-heading "${p}" "${root}" || true
  echo
done
