#!/usr/bin/env bash
# Uploads the built web app (build/web) to the existing Netlify site
# https://shajarat-family-tree.netlify.app
#
# Needs NETLIFY_AUTH_TOKEN in the environment (a personal access token of an
# account with access to the site; never commit it). Optional
# NETLIFY_SITE_ID to deploy to another site.
#
#   ./tool/build_web.sh && ./tool/deploy_netlify.sh
set -euo pipefail
cd "$(dirname "$0")/.."
site=${NETLIFY_SITE_ID:-2d69c81a-f5b7-4947-be8d-c3f38d17e20a}
: "${NETLIFY_AUTH_TOKEN:?set NETLIFY_AUTH_TOKEN}"
[ -f build/web/index.html ] || { echo "Run ./tool/build_web.sh first" >&2; exit 1; }
npx --yes netlify-cli@17 deploy --dir build/web --prod --site "$site"
