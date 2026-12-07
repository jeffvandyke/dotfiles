# macOS keyboard interop (Linux conventions on a Mac)

Makes a Mac behave like GNOME/Linux so one set of muscle memory works on both machines
(shared Ergodox over a KVM). Linux/Windows conventions are the reference; the Mac is adapted.
Design and rationale: [docs/linux-interop-design.md](docs/linux-interop-design.md).

## What's here

```
mac/
├── karabiner/karabiner.json      # all key/mouse remaps (COPIED to ~/.config/karabiner/, not symlinked)
├── karabiner/check-config.py     # structural checks: python3 -I mac/karabiner/check-config.py mac/karabiner/karabiner.json
├── hammerspoon/                  # scroll over Chrome's tab strip to switch tabs; Ctrl+scroll zooms browser pages
├── prefs/                        # exported Easy Move+Resize (userPrefs) and Rectangle preferences
├── Brewfile                      # the apps
├── link-mac.sh                   # symlinks configs into place (re-runnable, backs up first)
├── apply-prefs.sh                # imports prefs/ (quit the apps first)
├── test/test-link-mac.sh         # sandboxed test for link-mac.sh (throwaway $HOME)
└── docs/
    ├── how-it-works.md           # rule order, every chord, how to change/debug/recover, verification record
    ├── known-issues.md           # open issues and resolved ones: REPORT NEW PROBLEMS HERE
    └── linux-interop-design.md   # why it is built this way (original design + deviations as built)
```

**Where to go:** something broken or odd -> [docs/known-issues.md](docs/known-issues.md) (add an entry).
Wondering how a chord works or want to change one -> [docs/how-it-works.md](docs/how-it-works.md).
Setting up a new Mac -> the next section.

## Fresh Mac setup

1. Clone and install the apps:
   ```sh
   git clone git@github.com:jeffvandyke/dotfiles.git ~/dotfiles
   brew bundle --file=~/dotfiles/mac/Brewfile
   ```
   (If Karabiner-Elements is already installed by hand: `HOMEBREW_BUNDLE_CASK_SKIP=karabiner-elements brew bundle --file=...`.)
2. Open each app once and grant permissions in System Settings > Privacy & Security:
   Karabiner-Elements (Input Monitoring; approve its driver extension and, if asked, the
   Karabiner-VirtualHIDDevice daemon), and Accessibility for Hammerspoon, Rectangle and Easy Move+Resize.
3. Link the configs:
   ```sh
   ~/dotfiles/mac/link-mac.sh
   ```
4. Import the app preferences (quit Easy Move+Resize and Rectangle first):
   ```sh
   ~/dotfiles/mac/apply-prefs.sh
   ```
5. **Reload Hammerspoon after granting Accessibility** (a tap started before the grant is silently disabled), then confirm:
   ```sh
   hs -t 5 -c 'hs.reload()'; sleep 3; hs -t 5 -c 'print(scrollTabs.isRunning())'   # prints true
   ```
   Always pass `-t` to `hs`: without it the client hangs forever if Hammerspoon isn't answering.
6. **Pointing devices.** Karabiner only remaps mice that are enabled in `devices[]`, and the click rules
   (Ctrl+click, Super+click) need that. `karabiner.json` enables the Logitech USB receiver (1133:50504).
   For a different mouse, enable it in Karabiner > Devices ("Modify events") and commit the result.
7. System Settings > Trackpad/Mouse: **Natural scrolling off** (matches Linux for wheel and trackpad;
   Scroll Reverser is not needed). Add Karabiner-Elements, Easy Move+Resize, Rectangle and Hammerspoon to Login Items.

## Chord table (Linux action -> what you press)

| Action | Press | Notes |
|---|---|---|
| Copy/paste/cut/undo/select all/find/save/new/close/new tab... | Ctrl+key | Catch-all Ctrl -> Cmd in GUI apps |
| Redo | Ctrl+Y | -> Cmd+Shift+Z |
| Address bar / reload / tab N | Ctrl+L / Ctrl+R / Ctrl+1-9 | Browsers only |
| History / downloads / view source / devtools | Ctrl+H / Ctrl+J / Ctrl+U / Ctrl+Shift+I | Browsers only (Chrome conventions) |
| Terminal copy/paste/new tab/close/new window/find | Ctrl+Shift+C/V/T/W/N/F | Terminals (herdr binds these natively, no translation); plain Ctrl+C stays SIGINT |
| Terminal tab prev/next, select tab | Ctrl+PgUp/PgDn, Alt+1-9 | |
| Tile left/right, maximize, restore | Super+Left/Right, Super+Up, Super+Down | Via Rectangle |
| Move window to other display | Super+Shift+Left/Right | Via Rectangle |
| Move / resize window | Super+drag / Super+right-drag | Easy Move+Resize on Cmd+Ctrl+Opt |
| Open a link in a terminal / new tab in a browser | Ctrl+click | Mouse only, see limitations |
| Launcher | tap Super | Spotlight |
| Lock screen | Super+L | |
| Screenshot UI / area to clipboard | Print Screen / Super+Shift+S | |
| Switch apps | Alt+Tab | Mission Control is on Cmd+Tab |
| Switch tabs | Scroll over Chrome's tab strip | Hammerspoon |
| Zoom a web page | Ctrl+scroll | Hammerspoon sends Cmd+= / Cmd+-; browsers only, not on Figma tabs |

Ignored on purpose: remote-desktop/VM apps (the remote OS handles keys), the built-in keyboard's physical layout.

Notes on the table:
- **Super+Down** is Rectangle's *Restore*. It works on a maximized window but is not the same as GNOME's behavior;
  parity is an open item in [known-issues](docs/known-issues.md).
- **Super+Shift+Left/Right** (move to another display) is configured but untested: there was only one display.
- Everything in the table was hand-tested on 2026-12-03 except the items listed as untested or inferred in the
  [verification record](docs/how-it-works.md#verification-record-hand-tested-2026-12-03).

## Notes, gotchas and known limitations

- **Ctrl+click links in terminals:** Ctrl+click becomes Cmd+click (Karabiner), which herdr treats as "open link".
  Easy Move+Resize is deliberately on Cmd+Ctrl+Opt, a chord only the Super+click rule produces, so the two
  never collide. Before this setup Super+click started a window drag and swallowed the click.
- **Built-in trackpad is not remapped.** Enabling it in `devices[]` made the trackpad unresponsive, so on the
  trackpad Ctrl+click is still macOS's right-click. Use a mouse for Ctrl+click.
- **Hover underline:** herdr underlines a link only while a real Cmd is held, so Ctrl+click opens links but the
  underline doesn't appear. Cosmetic.
- **Easy Move+Resize keeps its settings in a generic `userPrefs` defaults domain**, not its bundle ID
  (`defaults read userPrefs`).
- **VS Code / Cursor** run their own Windows-style keymap, so most Ctrl rules skip them (see the design doc).
- **`karabiner.json` is copied, not symlinked.** Karabiner's GUI replaces a symlink with a regular file on its
  first save, and edits made through a symlink's *target* did not trigger a reload (the config was only re-read
  after a Karabiner restart or a GUI save). `link-mac.sh` copies it (backing up a differing local file first). After changing settings in
  the Karabiner GUI, copy the result back and commit it:
  `cp ~/.config/karabiner/karabiner.json ~/dotfiles/mac/karabiner/karabiner.json`.
  After editing the repo copy, run `link-mac.sh` again to push it live.
- **Scroll tab switching** is tuned in `hammerspoon/scrolltabs.lua` (`TAB_STRIP_HEIGHT`, `INVERT`, ...).
  Logic tests: `luajit mac/hammerspoon/scrolltabs_logic_test.lua` (run from the repo root).
- **Ctrl+scroll zoom** is tuned in `hammerspoon/scrollzoom.lua` (`ZOOM_APPS`, `PASSTHROUGH_TITLES`, `POINTS_PER_STEP`).
  Logic tests: `luajit mac/hammerspoon/scrollzoom_logic_test.lua`.
- Not tracked: Karabiner's `automatic_backups/` and old backups, and apps unrelated to keyboard quirks.
