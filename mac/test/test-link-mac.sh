#!/usr/bin/env bash
# Sandbox test for mac/link-mac.sh. Runs the script against a throwaway $HOME, never the real one.
# Usage: bash mac/test/test-link-mac.sh      (prints PASS/FAIL per assertion; exits 1 on any FAIL)
#
# HAZARD this test is written around: never write to a path in the sandbox that might be a symlink into the
# repo (an early version did `echo x > $K` after the script had symlinked $K, which overwrote the repo's
# karabiner.json). Always `rm -f` the destination first.
set -u
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
T=$(mktemp -d)
K="$T/.config/karabiner/karabiner.json"
BK="$T/.config/mac-dotfiles-backup"
mkdir -p "$T/.config/karabiner" "$T/.hammerspoon"
fails=0
ok() { if eval "$2"; then echo "PASS: $1"; else echo "FAIL: $1"; fails=$((fails + 1)); fi; }
run() { HOME="$T" bash "$REPO/link-mac.sh" >/dev/null 2>&1; }
nbackups() { find "$BK" -name karabiner.json 2>/dev/null | wc -l | tr -d ' '; }

echo '{"old":true}' > "$K"
run
ok "karabiner.json is a regular file, not a symlink" '[[ -f "$K" && ! -L "$K" ]]'
ok "content equals the repo copy" 'cmp -s "$K" "$REPO/karabiner/karabiner.json"'
ok "pre-existing file was backed up" '[[ $(nbackups) -eq 1 ]]'

run
ok "re-run with an identical file makes no extra backup" '[[ $(nbackups) -eq 1 ]]'

rm -f "$K"; ln -s /nonexistent "$K"
run
ok "a stale symlink is replaced by a regular file" '[[ -f "$K" && ! -L "$K" ]] && cmp -s "$K" "$REPO/karabiner/karabiner.json"'

rm -f "$K"; echo 'edited-in-gui' > "$K"
run
ok "a locally edited file is backed up before being overwritten" '[[ $(nbackups) -eq 2 ]]'
ok "repo karabiner.json was not modified by the test" '[[ "$(head -c 1 "$REPO/karabiner/karabiner.json")" == "{" ]]'
ok "hammerspoon files are symlinks" '[[ -L "$T/.hammerspoon/init.lua" && -L "$T/.hammerspoon/scrolltabs.lua" && -L "$T/.hammerspoon/scrolltabs_logic.lua" && -L "$T/.hammerspoon/scrollzoom.lua" && -L "$T/.hammerspoon/scrollzoom_logic.lua" ]]'

rm -rf "$T"
[[ $fails -eq 0 ]] && echo "all passed" || { echo "$fails failed"; exit 1; }
