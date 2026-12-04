# Linux-convention keymap on macOS — design

Date: 2026-12-02
Status: implemented; see ../README.md for setup. Written 2026-12-02; reconciled with what was built in the "Deviations" section.
This is the *original design* and the reasoning behind it. For how things behave today read [how-it-works.md](how-it-works.md);
for open problems, [known-issues.md](known-issues.md). Where this doc and those differ, those win.

## Goal

Make the Mac behave like the Linux tower (GNOME/Manjaro, shared KVM) so one set of muscle memory
works on both. Linux/Windows conventions are the reference; the Mac is the odd one out.
Keyboards: external Ergodox (Super bottom-left next to up/down, Ctrl/Alt on the thumbs) and the Mac's
built-in keyboard (used occasionally). The physical-layout difference is accepted, so the built-in
keyboard is NOT remapped.

## Current state (discovered)

- `~/.config/karabiner/karabiner.json`: 42 complex-modification rules, one per key, each repeating a
  ~30-app exclusion list. Only a Logitech device (1133:50475) is ignored; the Ergodox is not.
  Karabiner-Elements was installed by hand (not brew-managed). No secrets in the file (device IDs only).
- Ctrl+<key> -> Cmd+<key> exists for C V X Z Y A S N F W T B I L R, 1-9 (browsers), Home/End, Ctrl+arrows,
  Ctrl+Backspace. Alt+Tab -> Cmd+Tab. Cmd+Tab -> Mission Control. Alt+F4 -> Cmd+Q.
- Terminals and herdr are excluded from the remaps, so plain Ctrl passes through there, but there is no
  Linux-style Ctrl+Shift layer: herdr binds `cmd-t`, `cmd-w`, ... and Linux muscle memory sends Ctrl+Shift+T.
- "Ctrl+Left Click -> Cmd+Left Click" has no app condition, so it fires in every app.
- herdr opens terminal links on Cmd-click (macOS) and has no `link_handlers` override in any layout.
- Easy Move+Resize (brew cask `easy-move+resize`, a login item) is running; the user holds Super alone
  (= Cmd) to move/resize. It has no prefs plist, so it is on defaults or an unreadable setting.
- Natural scrolling is already off (`com.apple.swipescrolldirection = 0`): mouse wheel and trackpad scroll
  the Linux way. Scroll Reverser is not installed and not needed.
- Not installed: Rectangle, Hammerspoon.
- Other installed apps are not keyboard/Mac-quirk related and stay out of the repo.

## Design

Approach: hand-edited `karabiner.json` (back it up first), no generator. Two app lists, each pasted
into the rules that need it:

- TERMINALS: iTerm, Terminal, Hyper, Alacritty, kitty, herdr (`dev.herdr.app`).
- PASSTHROUGH: RDP, VMs, Parsec, X11 (the remote OS does its own mapping; no remapping at all).

Rule order (first match wins):

1. **Specific rules** — unchanged: Home/End, Ctrl+arrows, Ctrl+Backspace, Alt+Tab, Alt+F4, Finder F2/Delete.
2. **Exceptions to the catch-all**
   - Ctrl+H -> Cmd+Y (history), Ctrl+J -> Cmd+Shift+J (downloads), Ctrl+U -> Cmd+Opt+U (view source): browsers only.
   - Ctrl+Shift+I -> Cmd+Opt+I (devtools).
   - Ctrl+Tab and Ctrl+Space pass through.
   - Existing per-app carve-outs (e.g. VS Code for Ctrl+N/W/F5) are kept as-is.
3. **GUI catch-all** — Ctrl+<key> -> Cmd+<key> (`optional: any`, so Shift/Alt carry through), in every app except
   TERMINALS and PASSTHROUGH. Replaces the 13 per-key rules for c v x z a w t s n f g b i. The existing rules
   have *different* app exclusions, so the catch-all is three groups that preserve today's behavior:
   - Group A, `c v x z a t`: unless TERMINALS/PASSTHROUGH. (Ctrl+T was previously excluded from only 8 apps,
     so it was remapped inside kitty/Alacritty; it now follows TERMINALS. Intentional.)
   - Group W, `w`: also excluded in Cursor (`com.todesktop.230313mzl4w4u92`) but still remapped in VS Code.
   - Group B, `s n f b i` plus new keys `d e g k o p q` and `, . / ; ' [ ] \ - =`: also excluded in VS Code and
     Cursor, which run their own Windows-style keymap.
   - Keys that keep dedicated rules and are NOT in the catch-all: `y` (Ctrl+Y -> Cmd+Shift+Z redo), `l`, `r` and
     `1-9` (browsers only, deliberately), `h j u` (browser-only exceptions below).
4. **Terminal layer** (TERMINALS only; plain Ctrl passes through so Ctrl+C stays SIGINT)
   - Ctrl+Shift+C/V/T/W/N/F -> Cmd+C/V/T/W/N/F.
   - Ctrl+PgUp/PgDn -> Cmd+Shift+[ / ] (previous/next tab).
   - Alt+1-9 -> Cmd+1-9 (tab select).
   - herdr `keys.json` is not modified.
5. **Window management and system keys**
   - Install Rectangle, keep its default Ctrl+Opt+arrow hotkeys (avoids colliding with Home/End, which emit Cmd+arrows).
   - GNOME semantics onto Rectangle's defaults: Super+Left/Right -> Ctrl+Opt+Left/Right (half), Super+Up ->
     Ctrl+Opt+Return (maximize), Super+Down -> Ctrl+Opt+Delete (restore), Super+Shift+Left/Right ->
     Ctrl+Opt+Cmd+Left/Right (previous/next display). Rectangle's real defaults must be confirmed after its
     first launch (it has no prefs yet); adjust this table if they differ.
   - Super+L -> Ctrl+Cmd+Q (lock); Print Screen -> Cmd+Shift+5 (interactive screenshot UI, like GNOME);
     Super+Shift+S -> Cmd+Ctrl+Shift+4 (area to clipboard).
   - **Bare Super tap -> Spotlight (Cmd+Space)**, via `to_if_alone` on left Cmd only (the Ergodox has only a
     left Windows key). Matches GNOME, where tapping Super and typing searches. Must not fire when Super is
     used in a chord, a click or a drag (arrows, Easy Move+Resize); verify that a mouse button cancels the tap.
6. **Click rules and Easy Move+Resize (fixes flaky URL clicks)**
   - Problem: Ctrl+click (open link) and Super+click/drag (move window) both arrive as Cmd+click, so
     Easy Move+Resize on Cmd can swallow the click herdr needs to open a link. Hypothesis, not yet reproduced.
   - New rules: physical Super+Left Click -> Cmd+Ctrl+Opt+Left Click, and Super+Right Click -> Cmd+Ctrl+Opt+Right
     Click (Easy Move+Resize moves with left-drag and resizes with right-drag).
   - Set Easy Move+Resize to Cmd+Ctrl+Opt (a chord no other rule produces).
   - "Ctrl+Left Click -> Cmd+Left Click" stays global. (An earlier draft scoped it to Finder and terminals, but
     that would break Ctrl+click-to-open-in-new-tab in browsers, a Linux convention. Once Easy Move+Resize
     listens on Cmd+Ctrl+Opt the scoping is unnecessary.) Side effect: physical Super+click no longer opens a
     link in a new tab; Ctrl+click does, as on Linux.
7. **Scroll-wheel tab switching (Chrome, plus Brave if installed)** — Hammerspoon script
   - Active only when Chrome/Brave is frontmost and the pointer is in the tab-strip band at the top of the window.
   - Scroll -> Ctrl+Tab / Ctrl+Shift+Tab; the original scroll event is swallowed.
   - Trackpad deltas are accumulated against a threshold so a smooth swipe doesn't skip many tabs.
   - Direction matches Chrome on Linux; one-line flip.
   - Needs Accessibility permission (user grants in System Settings).

## Repo layout (`~/dotfiles/mac/`, public repo)

Follows the existing `herdr/` pattern: per-tool folder, README, re-runnable link script that backs up
existing files before symlinking.

```
mac/
├── README.md                  # fresh-Mac setup, what each tool fixes, manual steps
├── Brewfile                   # interop-related casks only
├── link-mac.sh                # symlink configs; safe to re-run; backs up existing files
├── docs/linux-interop-design.md  # this design, committed for reference (docs/superpowers/ is NOT committed)
├── karabiner/karabiner.json   # the rewritten config (only this file; never automatic_backups/)
├── karabiner/check-config.py  # stdlib structural checks for karabiner.json
├── hammerspoon/init.lua       # scroll-wheel tab switching
├── rectangle/RectangleConfig.json  # exported settings
└── easy-move-resize/          # modifier setting (script or documented manual step) + notes
```

- **Brewfile:** `karabiner-elements`, `easy-move+resize`, `rectangle`, `hammerspoon`. Karabiner was installed by hand here,
  so the README notes `brew install --cask --adopt karabiner-elements` for this machine.
- **README also documents** (setup-only, nothing to track): grant Accessibility/Input Monitoring to Karabiner,
  Hammerspoon, Rectangle and Easy Move+Resize; natural scrolling off; Karabiner's login item; why Scroll Reverser is
  not needed; the full chord table (Linux action -> what the Mac receives).
- **Easy Move+Resize chord:** record the exact preference key by setting it in the UI once and reading back with
  `defaults read org.dmarcotte.Easy-Move-Resize`; do not guess the key name.
- **Karabiner symlink:** confirm Karabiner keeps a symlinked `karabiner.json` when its GUI saves. If not,
  fall back to copy-on-link with a documented sync step.
- **Public-repo safety:** before any commit, scan the new files for the username, home paths, email,
  hostnames, tokens. Device vendor/product IDs are generic and fine.
- **Git:** `~/dotfiles` is on `master`; implementation happens on a new branch. Nothing is committed or pushed
  unless the user asks.

No installs are needed: Rectangle and Hammerspoon are already installed.

## Risks and checks

- Chained remaps: Karabiner is believed not to re-process its own output, so Ctrl->Cmd followed by
  Super+arrows->Ctrl+Opt should not loop. Verify with Karabiner EventViewer; do not assume.
- The URL-click diagnosis is a hypothesis. Verify by reproducing before and after the click-rule change.
- Hammerspoon (scroll) and Easy Move+Resize (drag) are separate event taps and should not interfere; confirm in use.
- Super tap -> Spotlight must not misfire during Super+click/drag or Super+arrows.

## Verification

1. Back up `karabiner.json` (timestamped) before any edit.
2. Validate JSON; lint with `karabiner_cli` if found; confirm Karabiner reloads without errors.
3. Diff rule order before/after.
4. Run `link-mac.sh` twice to confirm it is idempotent and backs up pre-existing files.
5. Hand-test checklist (Claude cannot type into the session): Ctrl+Shift+T in herdr, Ctrl+C SIGINT in a
   terminal, Ctrl+O/P/D in a GUI app, Super+Left/Right/Up, Super tap -> Spotlight, Super+drag move,
   Ctrl+click on a URL in herdr, scroll over the Chrome tab strip.

## Open items

- Brave is already in the scroll helper's bundle list (`com.brave.Browser`); it does nothing until installed.
- Hammerspoon and Rectangle were installed by the user with brew casks (2026-12-03); the plan does not install them.

## Out of scope

Built-in keyboard remapping, Kanata/keyd, a generated (karabiner.ts) config, any change to herdr's `keys.json`,
tracking Karabiner backups or unrelated apps.

## Deviations (as built)

- Rectangle and Easy Move+Resize preferences are exported to `mac/prefs/*.plist` and imported with
  `apply-prefs.sh`, instead of per-app folders. Easy Move+Resize's domain is the generic `userPrefs`, not its bundle ID.
- The catch-all is three groups (A/W/B) to preserve today's per-key app exclusions; Ctrl+T now follows the
  terminal list. Keys with dedicated rules (`y l r h j u 1-9`) are outside it.
- "Ctrl+Left Click -> Cmd+Left Click" stayed global (scoping it would have broken Ctrl+click in browsers).
- Super+Up/Down map to Rectangle's maximize/restore (Ctrl+Opt+Return / Ctrl+Opt+Delete), not top/bottom half.
- Print Screen -> Cmd+Shift+5 (screenshot UI); Super+Shift+S -> Cmd+Ctrl+Shift+4 (area to clipboard).
- **Pointing devices (not in the original design).** Karabiner ignores mice unless `devices[]` enables them, so the
  click rules, including the pre-existing Ctrl+click rule, never fired. The Logitech USB receiver (1133:50504) is
  now enabled. Enabling the built-in trackpad made it unresponsive and was reverted, so Ctrl+click works with the
  mouse only. `check-config.py` asserts both.
- **Baseline evidence for the URL-click bug (2026-12-03, before the change):** Super+click started a window drag
  with no movement (and herdr drew the link underline), i.e. Easy Move+Resize on Cmd swallowed the click;
  Ctrl+click opened macOS's right-click menu because the Ctrl->Cmd click rule never applied to the mouse.
  After the change (Easy Move+Resize on Cmd+Ctrl+Opt, mouse enabled) Ctrl+click opens links and Super+drag still
  moves windows. herdr's hover underline does not appear for Ctrl (it needs a real Cmd).
- Hammerspoon needs a config reload after Accessibility is granted; `hs` must be called with `-t`.
- **`karabiner.json` is copied by `link-mac.sh`, not symlinked.** Observed 2026-12-03: Karabiner's GUI replaces a
  symlink with a regular file on first save, and its log shows no "Load karabiner.json" after edits made through
  the symlink: the config was re-read only when the core service restarted (13:52, XPC interruption) and at the
  15:05:52 GUI save. So repo edits did not apply on their own, which is also why reverting the trackpad change
  had no effect until a GUI save forced a reload.
- **Built-in trackpad recovery.** After the trackpad was enabled in `devices[]` it was unresponsive for about 70
  minutes (grabbed from 13:52). It worked again once Karabiner reloaded a config without that entry.
