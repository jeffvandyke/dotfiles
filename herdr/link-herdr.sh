#!/usr/bin/env bash
# link-herdr: link this repo's Herdr customizations into ~/.config/herdr-app.
# Safe to re-run: anything already at a target (a file, a folder, or a symlink pointing
# somewhere else, e.g. into another repo) is moved to a backup first, never overwritten
# blindly. A symlink that already points at this repo is left alone.
#
# What it links: keys.json (one file for Linux and macOS, see README),
# programs.json,
# mods/on-screen, plus bin/restore-herdr onto PATH
# and the herdr skill for omp/claude (omp reads ~/.agents/skills on Linux).
#
# It also runs bin/rebuild-forks, which generates layout main-md and the terminal-id fork
# mods from this machine's shipped ones.
#
# Shipped mods/layouts (spaces, agents, win98, main, ...) are NOT linked: a fresh
# Herdr install recreates them. tmux-prefix is not included (fetch it again from
# its source if you want it).
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"      # .../dotfiles/herdr
APP="$HOME/.config/herdr-app"
BACKUP="$APP/.backup-pre-dotfiles/$(date +%Y%m%d-%H%M%S)"

link() { # link <src> <dst>
  local src=$1 dst=$2
  if [[ ( -e "$dst" || -L "$dst" ) && "$(readlink "$dst")" != "$src" ]]; then
    mkdir -p "$BACKUP/$(dirname "${dst#"$APP"/}")"
    mv "$dst" "$BACKUP/${dst#"$APP"/}"
    echo "backed up existing: ${dst#"$HOME"/} -> ${BACKUP#"$HOME"/}"
  fi
  mkdir -p "$(dirname "$dst")"
  ln -sfn "$src" "$dst"
  echo "linked ${dst#"$HOME"/}"
}

[[ -d "$APP" ]] || { echo "error: $APP not found - install Herdr and start it once first (https://herdr.dev)" >&2; exit 1; }

link "$REPO/app/keys.json"            "$APP/keys.json"

# settings.json is per machine (zoom, display) and the app rewrites it, so it is not linked.
# An earlier version of this script linked it into the repo: turn that link into a plain copy.
if [[ -L "$APP/settings.json" ]]; then
  cp "$APP/settings.json" "$APP/settings.json.tmp" && mv -f "$APP/settings.json.tmp" "$APP/settings.json"
  echo "settings.json: was a symlink, now a plain copy"
fi
link "$REPO/app/programs.json"        "$APP/programs.json"

mkdir -p "$APP/mods"
link "$REPO/app/mods/on-screen"       "$APP/mods/on-screen"

# Mods an earlier version linked and we no longer keep: drop the (now dangling) links.
for old in files-md md-view terminal-ids; do
  if [[ -L "$APP/mods/$old" ]]; then rm "$APP/mods/$old"; echo "removed old link mods/$old"; fi
done

# Layout main-md and the terminal-id fork mods are generated from this Herdr version's shipped
# ones (see bin/rebuild-forks), so they are not linked. Re-run it after every Herdr upgrade.
"$REPO/bin/rebuild-forks" || echo "WARNING: rebuild-forks failed (see above): the terminal-id layout is not updated. Continuing."

# Session snapshot/restore (macOS: uses launchd; see `restore-herdr install`)
mkdir -p "$HOME/.local/bin"
ln -sfn "$REPO/bin/restore-herdr" "$HOME/.local/bin/restore-herdr"
echo "linked ~/.local/bin/restore-herdr  (then run: restore-herdr install --auto)"

# Agent skill for omp and claude
for skill_home in "$HOME/.omp/agent/skills" "$HOME/.agents/skills" "$HOME/.claude/skills"; do
  mkdir -p "$skill_home"
  link "$REPO/skills" "$skill_home/herdr"
done

echo
echo "done. Restart the Herdr app (or just edit a mod) and check: herdr-app status"
