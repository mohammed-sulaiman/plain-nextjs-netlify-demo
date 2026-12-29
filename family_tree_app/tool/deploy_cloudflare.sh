#!/usr/bin/env bash
# Uploads the built web app (build/web) to Cloudflare Pages.
#
# Needs, in the environment (never commit them):
#   CLOUDFLARE_API_TOKEN   token with "Cloudflare Pages: Edit" permission
#   CLOUDFLARE_ACCOUNT_ID  the Cloudflare account id
# Optional:
#   CF_PAGES_PROJECT       Pages project name (default: shajarat-family-tree)
#
#   ./tool/build_web.sh && ./tool/deploy_cloudflare.sh
#
# The first run creates the Pages project if it does not exist yet.
set -euo pipefail
cd "$(dirname "$0")/.."
project=${CF_PAGES_PROJECT:-shajarat-family-tree}
: "${CLOUDFLARE_API_TOKEN:?set CLOUDFLARE_API_TOKEN}"
: "${CLOUDFLARE_ACCOUNT_ID:?set CLOUDFLARE_ACCOUNT_ID}"
[ -f build/web/index.html ] || { echo "Run ./tool/build_web.sh first" >&2; exit 1; }

npx --yes wrangler@4 pages project list 2>/dev/null | grep -q " $project " ||
  npx --yes wrangler@4 pages project create "$project" --production-branch main
npx --yes wrangler@4 pages deploy build/web --project-name "$project" \
  --branch main --commit-dirty=true
