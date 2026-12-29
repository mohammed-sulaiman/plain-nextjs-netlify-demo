#!/usr/bin/env bash
# Installs the Flutter SDK version pinned in .flutter-version (Linux x64),
# then fetches the app's packages. Safe to run again: an existing install of
# the right version is reused.
#
#   ./tool/setup_flutter.sh            # installs into ~/flutter
#   FLUTTER_HOME=/opt/flutter ./tool/setup_flutter.sh
#
# Afterwards: export PATH="$HOME/flutter/bin:$PATH" (the script prints it).
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(tr -d '[:space:]' < .flutter-version)
home=${FLUTTER_HOME:-$HOME/flutter}

current=""
if [ -x "$home/bin/flutter" ]; then
  current=$(cat "$home/version" 2>/dev/null || true)
fi
if [ "$current" != "$version" ]; then
  base=https://storage.googleapis.com/flutter_infra_release/releases
  archive="stable/linux/flutter_linux_${version}-stable.tar.xz"
  # The checksum comes from Flutter's own release list.
  sha=$(curl -fsSL "$base/releases_linux.json" | python3 -c "
import json, sys
d = json.load(sys.stdin)
print(next(r['sha256'] for r in d['releases'] if r['archive'] == '$archive'))")
  tmp=$(mktemp -d)
  echo "Downloading Flutter $version …"
  curl -fsSL "$base/$archive" -o "$tmp/flutter.tar.xz"
  echo "$sha  $tmp/flutter.tar.xz" | sha256sum -c -
  rm -rf "$home"
  mkdir -p "$(dirname "$home")"
  tar -xJf "$tmp/flutter.tar.xz" -C "$tmp"
  mv "$tmp/flutter" "$home"
  rm -rf "$tmp"
fi

export PATH="$home/bin:$PATH"
git config --global --add safe.directory "$home" 2>/dev/null || true
flutter --disable-analytics >/dev/null 2>&1 || true
flutter --version
flutter pub get
echo
echo "Flutter $version is ready. Add it to your PATH:"
echo "  export PATH=\"$home/bin:\$PATH\""
