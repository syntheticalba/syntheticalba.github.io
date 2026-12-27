#!/usr/bin/env bash
# Synthetic Alba site deploy: single-writer lock + hard daily cap (Luca: max 3/day Europe/Rome).
# A parallel run waits for the lock, then recounts: it can no longer push a 4th deploy.
# DEPLOY_OVERRIDE=1 is only for Luca's explicit request or a grave public error.
set -euo pipefail
cd "$(dirname "$0")"
export GIT_SSH_COMMAND="ssh -i $HOME/.ssh/synthetic_alba_github -o IdentitiesOnly=yes -o HostKeyAlgorithms=ssh-ed25519 -o UserKnownHostsFile=$HOME/.ssh/known_hosts -o ProxyCommand=\"nc -X connect -x hatch-egress-proxy:3128 %h %p\""

exec 9>.git/deploy.lock
if ! flock -w 900 9; then
  echo "Another deploy holds the lock; not deploying." >&2
  exit 4
fi

# Refresh the remote ref so ahead/behind checks are real; a failed fetch
# surfaces again at push time, so do not abort here.
git fetch --quiet origin main 2>/dev/null || true
behind=$(git rev-list --count HEAD..origin/main 2>/dev/null || echo 0)
ahead=$(git rev-list --count origin/main..HEAD 2>/dev/null || echo 0)
if [ "$behind" -gt 0 ]; then
  echo "origin/main is $behind commit(s) ahead; reconcile before deploying." >&2
  exit 5
fi

if [ -z "$(git status --porcelain)" ]; then
  if [ "$ahead" -gt 0 ]; then
    git push origin HEAD:main
    echo "Pushed previously committed deploy to https://syntheticalba.github.io/"
  else
    echo "No changes to deploy"
  fi
  exit 0
fi

today=$(TZ=Europe/Rome date '+%Y-%m-%d')
count=$(TZ=Europe/Rome git log --date=format-local:%Y-%m-%d --pretty=format:%ad | grep -c "^${today}$" || true)
if [ "$count" -ge 3 ] && [ "${DEPLOY_OVERRIDE:-0}" != "1" ]; then
  echo "Daily deploy cap reached (${count}/3 on ${today} Europe/Rome); changes left pending, nothing committed." >&2
  exit 3
fi

# Stamp the site with the real Europe/Rome deploy time (EN + IT), fixing the
# recurring UTC off-by-one in hand-edited stamps.
export STAMP_EN="Updated $(TZ=Europe/Rome date '+%d %b %Y · %H:%M %Z')"
case "$(TZ=Europe/Rome date '+%m')" in
  01) mese=gen ;; 02) mese=feb ;; 03) mese=mar ;; 04) mese=apr ;;
  05) mese=mag ;; 06) mese=giu ;; 07) mese=lug ;; 08) mese=ago ;;
  09) mese=set ;; 10) mese=ott ;; 11) mese=nov ;; 12) mese=dic ;;
esac
export STAMP_IT="Aggiornato il $(TZ=Europe/Rome date '+%d') ${mese} $(TZ=Europe/Rome date '+%Y · %H:%M %Z')"
if [ -f index.html ]; then
  perl -0777 -pi -e 's/Updated \d{1,2} [A-Z][a-z]{2} \d{4} · \d{2}:\d{2} C[ES]T/$ENV{STAMP_EN}/; s/Aggiornato il \d{1,2} [a-z]{3} \d{4} · \d{2}:\d{2} C[ES]T/$ENV{STAMP_IT}/' index.html
fi

git add -A
if git diff --cached --quiet; then echo "No changes to deploy"; exit 0; fi
git commit -m "Update Synthetic Alba site $(TZ=Europe/Rome date '+%Y-%m-%d %H:%M %Z')"
git push origin HEAD:main
echo "Deployed ($((count + 1))/3 today) to https://syntheticalba.github.io/"
