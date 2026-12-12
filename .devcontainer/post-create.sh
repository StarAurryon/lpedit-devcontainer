#!/usr/bin/env bash
# Container bootstrap (postCreateCommand).
# Idempotent: safe to run again.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ORG="StarAurryon"
REPOS=(lpedit lpedit-lib)
FRONTEND_DIR="$ROOT_DIR/lpedit/frontend"
LOCAL_HOOK="$ROOT_DIR/.devcontainer/postinstall.local.sh"

log() { printf '\n==> %s\n' "$*"; }

# The workspace is a bind mount: it is owned by the host uid, not by the
# container user, so git refuses to work in it without this.
git config --global --add safe.directory '*'

# Use SSH only when authentication actually works (key or forwarded agent),
# otherwise clone over HTTPS: both repositories are public.
git_url() {
    local repo=$1
    if [ -n "${SSH_AUTH_SOCK:-}" ] &&
        ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1 |
        grep -q 'successfully authenticated'; then
        echo "git@github.com:$ORG/$repo.git"
    else
        echo "https://github.com/$ORG/$repo.git"
    fi
}

for repo in "${REPOS[@]}"; do
    dst="$ROOT_DIR/$repo"
    if [ -d "$dst/.git" ]; then
        log "$repo already present, skipping clone"
        continue
    fi
    if [ -e "$dst" ] && [ -n "$(ls -A "$dst")" ]; then
        log "$repo exists but is not a git repository, skipping clone"
        continue
    fi
    log "cloning $ORG/$repo"
    git clone "$(git_url "$repo")" "$dst"
done

for repo in "${REPOS[@]}"; do
    if [ -f "$ROOT_DIR/$repo/go.mod" ]; then
        log "go mod download ($repo)"
        (cd "$ROOT_DIR/$repo" && go mod download)
    fi
done

if [ -f "$FRONTEND_DIR/package.json" ]; then
    log "yarn install (lpedit/frontend)"
    (cd "$FRONTEND_DIR" && yarn install)
fi

if [ -f "$LOCAL_HOOK" ]; then
    log "running postinstall.local.sh"
    bash "$LOCAL_HOOK"
else
    log "no postinstall.local.sh (copy postinstall.local.sh.example to add your own tools)"
fi

log "bootstrap done"
