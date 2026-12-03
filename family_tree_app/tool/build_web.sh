#!/usr/bin/env bash
# Release build of the web app, ready to upload as-is (e.g. to Netlify).
#  --wasm                    WebAssembly where the browser supports it (faster
#                            start-up and rendering), JavaScript otherwise.
#  --no-web-resources-cdn    Serve the rendering engine from the same site
#                            instead of a Google CDN: one connection fewer.
# web/netlify.toml is copied into build/web, so deploy that folder directly.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --wasm --no-web-resources-cdn "$@"

# index.html preloads fonts by URL; make sure the build still uses them.
for f in $(grep -o 'href="assets/[^"]*"' web/index.html | sed 's/href="//; s/"$//'); do
  if [ ! -e "build/web/$f" ]; then
    echo "WARNING: index.html preloads $f, which this build no longer uses." >&2
    echo "         Update the preload link in web/index.html." >&2
  fi
done
echo "Ready to deploy: $(pwd)/build/web"
