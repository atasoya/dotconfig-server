#!/usr/bin/env bash
# Usage: git clone <repo-url> && bash dotconfig-server/setup.bash
# Installs packages, copies dotfiles into $HOME, then deletes this clone.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.dotfiles-backup/$(date +%Y%m%d-%H%M%S)"
PACKAGES=(git curl wget vim tmux htop tree jq unzip rsync ncdu ca-certificates)

if [[ $EUID -eq 0 ]]; then
    SUDO=()
elif command -v sudo >/dev/null; then
    SUDO=(sudo)
else
    echo "Run as root or install sudo." >&2
    exit 1
fi

echo "==> Installing packages"
"${SUDO[@]}" apt-get update
"${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y "${PACKAGES[@]}"

echo "==> Installing dotfiles"
shopt -s dotglob
for src in "$REPO_DIR"/dotfiles/*; do
    dest="$HOME/$(basename "$src")"
    if [[ -e $dest ]] && ! cmp -s "$src" "$dest"; then
        mkdir -p "$BACKUP_DIR"
        mv "$dest" "$BACKUP_DIR/"
        echo "    backed up $dest"
    fi
    cp "$src" "$dest"
    echo "    installed $dest"
done

# Only reached on success (set -e), so a failed run leaves the clone for a retry.
if [[ -d $REPO_DIR/.git && -f $REPO_DIR/setup.bash && $REPO_DIR != "$HOME" && $REPO_DIR != / ]]; then
    echo "==> Removing $REPO_DIR"
    cd /
    rm -rf "$REPO_DIR"
fi

echo "Done."
if [[ -d $BACKUP_DIR ]]; then
    echo "Previous files backed up to $BACKUP_DIR"
fi
