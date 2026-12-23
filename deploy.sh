#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
# Deploy = commit + push to GitHub Pages repo. Auth must already be configured
# securely (gh auth / SSH key / credential helper); never embed tokens here.
git add -A
if git diff --cached --quiet; then echo "No changes to deploy"; exit 0; fi
git commit -m "Update Synthetic Alba site $(TZ=Europe/Rome date '+%Y-%m-%d %H:%M CET')"
git push origin HEAD:main
echo "Deployed. GitHub Pages will publish shortly."
