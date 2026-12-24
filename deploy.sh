#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export GIT_SSH_COMMAND="ssh -i $HOME/.ssh/synthetic_alba_github -o IdentitiesOnly=yes -o HostKeyAlgorithms=ssh-ed25519 -o UserKnownHostsFile=$HOME/.ssh/known_hosts -o ProxyCommand=\"nc -X connect -x hatch-egress-proxy:3128 %h %p\""
git add -A
if git diff --cached --quiet; then echo "No changes to deploy"; exit 0; fi
git commit -m "Update Synthetic Alba site $(TZ=Europe/Rome date '+%Y-%m-%d %H:%M CET')"
git push origin HEAD:main
echo "Deployed to https://syntheticalba.github.io/"
