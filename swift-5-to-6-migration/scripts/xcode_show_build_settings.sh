#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage:
  xcode_show_build_settings.sh (-workspace <.xcworkspace> | -project <.xcodeproj>) -scheme <SCHEME> [-configuration <Debug|Release>]

Examples:
  ./scripts/xcode_show_build_settings.sh -workspace MyApp.xcworkspace -scheme MyApp
  ./scripts/xcode_show_build_settings.sh -project MyApp.xcodeproj -scheme MyApp -configuration Debug
EOF
}

workspace=""
project=""
scheme=""
config=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    -workspace) workspace="$2"; shift 2;;
    -project) project="$2"; shift 2;;
    -scheme) scheme="$2"; shift 2;;
    -configuration) config="$2"; shift 2;;
    -h|--help) usage; exit 0;;
    *) echo "Unknown arg: $1"; usage; exit 2;;
  esac
done

if [[ -z "$scheme" ]]; then
  echo "ERROR: -scheme is required" >&2
  usage
  exit 2
fi

cmd=(xcodebuild -showBuildSettings)
if [[ -n "$workspace" ]]; then
  cmd+=(-workspace "$workspace")
elif [[ -n "$project" ]]; then
  cmd+=(-project "$project")
else
  echo "ERROR: -workspace or -project is required" >&2
  usage
  exit 2
fi
cmd+=(-scheme "$scheme")
if [[ -n "$config" ]]; then
  cmd+=(-configuration "$config")
fi

echo "Running: ${cmd[*]}"
echo

# Note: some settings may be absent depending on Xcode version / target type.
"${cmd[@]}" | egrep -i '(^\s*SWIFT_VERSION\s*=|^\s*SWIFT_STRICT_CONCURRENCY\s*=|^\s*SWIFT_APPROACHABLE_CONCURRENCY\s*=|^\s*SWIFT_DEFAULT_ACTOR_ISOLATION\s*=|^\s*OTHER_SWIFT_FLAGS\s*=|^\s*SWIFT_ACTIVE_COMPILATION_CONDITIONS\s*=)' || true
