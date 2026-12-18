#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

# Match backend/pubspec.yaml and compile on Vercel's Linux x64 builder.
dart_version=3.13.5
sdk_dir="$(mktemp -d)"
trap 'rm -rf -- "$sdk_dir"' EXIT
curl --fail --silent --show-error --location --retry 3 \
  "https://storage.googleapis.com/dart-archive/channels/stable/release/${dart_version}/sdk/dartsdk-linux-x64-release.zip" \
  --output "$sdk_dir/dart.zip"
unzip -q "$sdk_dir/dart.zip" -d "$sdk_dir"
dart="$sdk_dir/dart-sdk/bin/dart"

function_dir=.vercel/output/functions/__lostly.func
mkdir -p "$function_dir"
"$dart" pub get --enforce-lockfile
"$dart" compile exe bin/server.dart -o "$function_dir/lostly-api"
cp vercel/bridge.js "$function_dir/bridge.js"
cp vercel/supabase-ca.crt "$function_dir/supabase-ca.crt"
cp vercel/function.json "$function_dir/.vc-config.json"
cp vercel/routes.json .vercel/output/config.json
