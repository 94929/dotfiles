#!/usr/bin/env bash
set -euo pipefail

remote=git@github.com:94929/SiliconMonitor.git
revision=2b51f127ef7f5f0379eb05ba5ca772cd1134df11
dest="$HOME/Developer/SiliconMonitor"
export GIT_SSH_COMMAND="ssh -o BatchMode=yes -o StrictHostKeyChecking=yes"

if [[ ! -e "$dest" && ! -L "$dest" ]]; then
    mkdir -p "$HOME/Developer"
    git clone --single-branch --branch main "$remote" "$dest"
    git -C "$dest" checkout --detach "$revision"
fi
if [[ "$(git -C "$dest" rev-parse --show-toplevel)" != "$dest" ||
      "$(git -C "$dest" remote get-url origin)" != "$remote" ||
      "$(git -C "$dest" rev-parse HEAD)" != "$revision" ||
      -n "$(git -C "$dest" status --porcelain)" ]]; then
    echo "Keeping the existing Silicon Monitor checkout unchanged." >&2
    exit 1
fi
cd "$dest"
fnm exec --using=24 npm ci --no-audit --no-fund
fnm exec --using=24 npm test
fnm exec --using=24 npm run build
