# Known issues, limitations and open items

The living log for everything Mac-keymap related. **Report new issues here**: add an entry at the top of "Open",
with the date, what you pressed, what you expected, what happened, and the app (use Karabiner-EventViewer to see what
a key really sends). When fixed, move it to "Resolved" with the commit. Setup is in [../README.md](../README.md);
how things work is in [how-it-works.md](how-it-works.md).

## Open

### Super+Down does not match GNOME (wanted: parity)
- **Now:** Super+Down sends Ctrl+Opt+Delete, which is Rectangle's *Restore*. It works on a maximized window
  (verified 2026-12-03).
- **Gap:** the user reports GNOME 3 on the Linux tower does not behave the same way. Rectangle's Restore is a
  per-window "undo my last Rectangle move", which has no direct GNOME counterpart.
- **To do:** write down exactly what Super+Down does in GNOME on the tower for (a) a maximized window,
  (b) a half-tiled window, (c) a normal window. Then pick the matching Rectangle action (restore, minimize,
  center, ...) and change the Super+Down manipulator in the "Super+arrows" rule plus the table in `how-it-works.md`.
- **Status:** not started; waiting on the GNOME observations.

### Built-in trackpad is not remapped
- Enabling it in Karabiner's `devices[]` made it unresponsive, so it is deliberately off. On the trackpad,
  Ctrl+click is macOS's right-click, not "open link". Use the Logitech mouse for Ctrl+click.
- Super+drag (Easy Move+Resize) is a separate app and still works on the trackpad.

### herdr link underline does not appear with Ctrl
- herdr underlines a link only while a real Cmd is held. Ctrl+click opens links (Karabiner turns it into Cmd+click at
  click time) but there is no hover underline. Cosmetic.

### Browser chords use Chrome's Mac conventions
- Ctrl+H/J/U/Shift+I map to Chrome's Mac shortcuts. Firefox and Safari use different Mac shortcuts for some of these
  (e.g. Firefox view-source is Cmd+U), so they may not match there.

### Ctrl+scroll zoom: only Chrome is hand-verified
- Built after finding that Chrome on macOS ignores both Ctrl+scroll and Cmd+scroll (see `how-it-works.md`).
  Ctrl+scroll zoom in Chrome was confirmed by hand on 2026-12-04.
- **Not individually tested:** Ctrl+scroll over the tab strip (should zoom, not switch tabs), a Figma tab (should
  keep its own canvas zoom), and trackpad feel (tune `POINTS_PER_STEP` if one swipe jumps several steps).
- Works only in the browsers listed in `ZOOM_APPS`; the others use the same Cmd+= / Cmd+- shortcuts but are
  untested. Non-browser apps (VS Code, Preview, terminals, ...) are deliberately not covered.
- Figma tabs are recognised by the word "Figma" in the window title; a renamed tab or another canvas app
  (Google Maps, Miro, ...) needs an entry in `PASSTHROUGH_TITLES`.
- Hand-held test results (zoom steps, trackpad feel) may call for tuning `POINTS_PER_STEP`.

### Multi-display shortcuts are untested
- Super+Shift+Left/Right -> Rectangle's previous/next display. Only one display was available when this was built.

### Not individually hand-tested
- Terminal Ctrl+Shift+W/C/N and Alt+1-9: inferred from the verified terminal chords (Ctrl+Shift+V, and since
  2026-12-07 Ctrl+Shift+T, Ctrl+Shift+F and Ctrl+PgUp/PgDn) and from `check-config.py` (identical rule structure).
  If one misbehaves, report it here.
- Super+click must not open Spotlight (Super+drag was verified; a plain Super+click was not reported).

### Housekeeping observations (not diagnosed)
- Seven user-level `Karabiner-Core-Service` processes were running (oldest since Nov 30) next to the root daemon.
  No effect on behavior was found; they may be leftovers from Karabiner restarts.
- `devices[]` still contains a stale ignore entry for a Logitech keyboard interface with product ID 50475; the
  receiver now reports 50504. Harmless, left as it was.
- Ctrl+T used to be exempt from only 8 apps (so it was remapped inside kitty and Alacritty); it now follows the
  terminal list like the other keys.

### Setup gotchas to remember
- Hammerspoon must be reloaded after Accessibility is granted, or its scroll tap stays disabled.
- Always call `hs` with `-t 5`; without it the client hangs forever if Hammerspoon is not answering.
- Do not run long or blocking Lua through `hs -c` (sleeps, walking Chrome's Accessibility tree): it stalls Hammerspoon's
  main thread and macOS switches the scroll taps off. The watchdog in `init.lua` restarts them within 5 s, but avoid it.
  Setting `AXEnhancedUserInterface`/`AXManualAccessibility` on Chrome makes its Accessibility replies very slow too.
- A different mouse needs its own `devices[]` entry (Karabiner > Devices > "Modify events") for Ctrl+click to work.
- Tab-strip height (40 pt) is tuned for Chrome's default; change `TAB_STRIP_HEIGHT` if a theme or setting moves it.

## Resolved

### 2026-12-03: Ctrl+click and Super+click never worked
- **Cause:** Karabiner ignores pointing devices unless `devices[]` enables them, so every click rule (including the
  pre-existing Ctrl+click) never fired. Super+click also collided with Easy Move+Resize on Cmd, which swallowed the
  click (it started a drag with no movement).
- **Fix:** enable the Logitech mouse; Super+click now sends Cmd+Ctrl+Opt+click; Easy Move+Resize set to
  Cmd+Ctrl+Opt. Commits `07f343c` and `eb0b5f5`.

### 2026-12-03: built-in trackpad unresponsive after enabling it in Karabiner
- **Cause:** the `{"is_pointing_device": true}` entry I added made Karabiner grab the built-in trackpad (log:
  grabbed 13:52, released 15:05:52).
- **Fix:** removed the entry; `check-config.py` now forbids it. The trackpad worked again after Karabiner reloaded.

### 2026-12-03: Karabiner config symlink did not work
- **Cause:** Karabiner's GUI replaced the symlink on first save, and edits through the symlink did not trigger a
  reload.
- **Fix:** `link-mac.sh` copies `karabiner.json`. Commit `1c6eb4e`.
