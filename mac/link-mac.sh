#!/usr/bin/env bash
# link-mac: link this repo's macOS keyboard-interop configs into place.
# Safe to re-run: existing real files are backed up, never overwritten blindly.
#
# Installs: karabiner.json (copied) -> ~/.config/karabiner/, Hammerspoon config (symlinked) -> ~/.hammerspoon/.
# Does NOT install apps (see Brewfile) or import app preferences (see apply-prefs.sh).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"      # .../dotfiles/mac
BACKUP="$HOME/.config/mac-dotfiles-backup/$(date +%Y%m%d-%H%M%S)-$$"   # $$ keeps same-second runs from clobbering each other

link() { # link <src> <dst>
  local src=$1 dst=$2 rel
  if [[ -e "$dst" && ! -L "$dst" ]]; then
    rel="${dst#"$HOME"/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "backed up existing: $rel -> ${BACKUP#"$HOME"/}/$rel"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -sfn "$src" "$dst"
  echo "linked ${dst#"$HOME"/}"
}

# karabiner.json is COPIED, not symlinked, for two reasons found the hard way:
#  - Karabiner's GUI replaces a symlink with a regular file the first time it saves;
#  - edits made through a symlink's target did not trigger a Karabiner reload (only a restart or GUI save did).
# After changing settings in the Karabiner GUI, copy the result back into the repo:
#   cp ~/.config/karabiner/karabiner.json ~/dotfiles/mac/karabiner/karabiner.json
copy_karabiner() {
  local src="$REPO/karabiner/karabiner.json" dst="$HOME/.config/karabiner/karabiner.json" rel
  mkdir -p "$(dirname "$dst")"
  if [[ -L "$dst" ]]; then
    rm "$dst"                       # stale symlink from an earlier version of this script
  elif [[ -f "$dst" ]]; then
    if cmp -s "$src" "$dst"; then echo "karabiner.json already up to date"; return; fi
    rel="${dst#"$HOME"/}"
    mkdir -p "$BACKUP/$(dirname "$rel")"
    mv "$dst" "$BACKUP/$rel"
    echo "backed up existing: $rel -> ${BACKUP#"$HOME"/}/$rel"
  fi
  cp "$src" "$dst"
  echo "copied .config/karabiner/karabiner.json"
}
copy_karabiner

for f in init scrolltabs scrolltabs_logic scrollzoom scrollzoom_logic; do
  link "$REPO/hammerspoon/$f.lua" "$HOME/.hammerspoon/$f.lua"
done

echo
echo "done. Karabiner reloads karabiner.json by itself; restart Hammerspoon to load its config."
