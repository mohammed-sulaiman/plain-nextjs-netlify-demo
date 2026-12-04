#!/usr/bin/env bash
# Release build of the web app, ready to upload as-is (e.g. to Netlify).
#  --wasm                    WebAssembly where the browser supports it (faster
#                            start-up and rendering), JavaScript otherwise.
#  --no-web-resources-cdn    Serve the rendering engine from the same site
#                            instead of a Google CDN: one connection fewer.
#  --web-content-hash        Put a content hash in the app and asset file
#                            names, so browsers always fetch the files of a
#                            new deploy (a stale cached icon font showed new
#                            icons as empty circles).
# web/netlify.toml is copied into build/web, so deploy that folder directly.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --wasm --no-web-resources-cdn --web-content-hash "$@"

# index.html preloads fonts by their plain path; point each preload at the
# hashed file of this build (e.g. NotoSansArabic-Regular.142ddb5b.ttf).
for f in $(grep -o 'href="assets/[^"]*"' web/index.html | sed 's/href="//; s/"$//'); do
  dir=$(dirname "$f"); base=$(basename "$f"); stem="${base%.*}"; ext="${base##*.}"
  hashed=$(cd build/web && ls "$dir/$stem".*."$ext" 2>/dev/null | head -1)
  if [ -n "$hashed" ]; then
    sed -i "s#href=\"$f\"#href=\"$hashed\"#" build/web/index.html
  elif [ ! -e "build/web/$f" ]; then
    echo "WARNING: index.html preloads $f, which this build no longer has." >&2
  fi
done
echo "Ready to deploy: $(pwd)/build/web"
