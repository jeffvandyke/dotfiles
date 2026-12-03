#!/usr/bin/env bash
# link-mac: link this repo's macOS keyboard-interop configs into place.
# Safe to re-run: existing real files are backed up, never overwritten blindly.
#
# Links: karabiner.json -> ~/.config/karabiner/, Hammerspoon config -> ~/.hammerspoon/.
# Does NOT install apps (see Brewfile) or import app preferences (see apply-prefs.sh).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"      # .../dotfiles/mac
BACKUP="$HOME/.config/mac-dotfiles-backup/$(date +%Y%m%d-%H%M%S)"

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

link "$REPO/karabiner/karabiner.json" "$HOME/.config/karabiner/karabiner.json"

for f in init scrolltabs scrolltabs_logic; do
  link "$REPO/hammerspoon/$f.lua" "$HOME/.hammerspoon/$f.lua"
done

echo
echo "done. Karabiner reloads karabiner.json by itself; restart Hammerspoon to load its config."
