# How the Mac keymap works

Reference for how each piece behaves, how to change it, and how to debug it. For setup see
[../README.md](../README.md); for why it is designed this way see [linux-interop-design.md](linux-interop-design.md);
for open problems see [known-issues.md](known-issues.md).

## The pieces

| Piece | Does | Config |
|---|---|---|
| **Karabiner-Elements** | Remaps keys and mouse buttons before apps see them | `karabiner/karabiner.json` |
| **Rectangle** | Tiles windows. Only responds to its own hotkeys (Ctrl+Opt+...) | `prefs/com.knollsoft.Rectangle.plist` |
| **Easy Move+Resize** | Super+drag moves, Super+right-drag resizes any window | `prefs/userPrefs.plist` (generic domain name) |
| **Hammerspoon** | Scroll over Chrome's tab strip switches tabs; Ctrl+scroll zooms browser pages | `hammerspoon/*.lua` |
| **macOS settings** | Natural scrolling off; apps need Accessibility/Input Monitoring | System Settings (see README) |

Rectangle and Easy Move+Resize know nothing about Linux. Karabiner translates *your* Linux-style chord into the
chord those apps listen for (e.g. Super+Left -> Ctrl+Opt+Left for Rectangle).

## Karabiner rule order (first match wins)

Karabiner tries rules top to bottom and the first matching manipulator handles the event. The 43 rules in
`karabiner.json` run in this order:

| Rules | What |
|---|---|
| 0-2 | Pre-existing: Ctrl+arrows / Ctrl+Shift+arrows / Ctrl+Backspace,Delete -> the Option versions |
| 3 | **Browser exceptions**: Ctrl+H -> Cmd+Y (history), Ctrl+J -> Cmd+Shift+J (downloads), Ctrl+U -> Cmd+Opt+U (view source), Ctrl+Shift+I -> Cmd+Opt+I (devtools). Chrome's Mac conventions; browsers only |
| 4-6 | **GUI catch-all**, groups A, W, B (below) |
| 7-9 | **Terminal layer** |
| 10-12 | **Super rules**: tap -> Spotlight, arrows -> Rectangle, Super+L / Print Screen / Super+Shift+S |
| 13-40 | Pre-existing: Ctrl+Y redo, Alt+F4, Home/End variants, Ctrl+L / Ctrl+R / Ctrl+1-9 (browsers only), F5, Alt+Tab -> Cmd+Tab, Cmd+Tab -> Mission Control, Ctrl+Esc / Ctrl+Shift+Esc, F2/Delete in Finder |
| 41 | **Super+click -> Cmd+Ctrl+Opt+click** |
| 42 | Pre-existing: Ctrl+click -> Cmd+click |

Only two orderings matter, and `check-config.py` enforces both: the browser exceptions (3) must come before the
catch-all (4-6), because Ctrl+Shift+I would otherwise match the `i` key in group B; and Super+click (41) must come
before Ctrl+click (42).

Karabiner does not feed a rule's output back into later rules, so Ctrl -> Cmd followed by Super rules does not
chain or loop (checked in Karabiner-EventViewer: one event per press, no repeating stream, for Ctrl+C and Super+Left).

## App groups

- **TERMINALS** (terminal layer applies; catch-all does not): Terminal, iTerm2, Hyper, Alacritty, kitty, herdr.
  herdr is on the list only for the catch-all exclusion and the mouse rules: it gets no terminal layer, see below.
- **PASSTHROUGH** (nothing is remapped): remote desktop, VMs and Parsec, X11. The remote OS does its own mapping.
  TERMINALS plus PASSTHROUGH is the long `frontmost_application_unless` list in the catch-all rules.
- **VS Code / Cursor**: run their own Windows-style keymap, so most Ctrl rules skip them.
- **Browsers** (browser-only rules): Chrome, Safari, Firefox (+ developer edition, nightly), Edge, Brave.

## The Ctrl -> Cmd catch-all

`Ctrl+<key>` becomes `Cmd+<key>`, with Shift/Alt carried through (so Ctrl+Shift+T is Cmd+Shift+T). Three groups
keep each key's historical app exclusions:

| Group | Keys | Skipped in |
|---|---|---|
| A | c v x z a t | terminals, passthrough apps |
| W | w | A's list plus Cursor (still remapped in VS Code) |
| B | s n f g b i d e k o p q , . / ; ' [ ] \ - = | A's list plus VS Code and Cursor |

Keys with their own dedicated rules and *not* in the catch-all: `y` (redo = Cmd+Shift+Z), `l` `r` `1-9` (browsers only,
deliberately: Cmd+L/R/digits mean other things elsewhere), `h` `j` `u` (browser exceptions; Cmd+H would hide the app).

## Terminal layer (TERMINALS only)

Plain Ctrl passes through untouched, so Ctrl+C is SIGINT. Linux terminal chords map to the Cmd versions the Mac
terminals understand:

- Ctrl+Shift+C / V / T / W / N / F -> Cmd+C / V / T / W / N / F
- Ctrl+PgUp / PgDn -> Cmd+Shift+[ / ] (previous / next tab)
- Alt+1-9 -> Cmd+1-9 (select tab)

**herdr is the exception.** It binds Linux chords itself (`herdr/app/keys.json`, shared with the Linux tower), so Karabiner
leaves its keyboard alone: no terminal layer, and Ctrl+Arrow / Ctrl+Shift+Arrow / Ctrl+Backspace are *not* turned into
Option+... either (herdr's `terminal` section binds `ctrl-left` etc. for word movement, while `alt-left` moves between panes).
Alt+h/j/k/l, Alt+arrows, Alt+1-9, Ctrl+1-9 and every `ctrl-shift-*` chord therefore reach herdr as pressed. This relies on herdr's
`option_as_alt` setting being `"on"` (set in the Mac's `~/.config/herdr-app/settings.json`; `herdr/app/settings.json` is the reference copy) so Option arrives as Alt. Ctrl+click -> Cmd+click is unchanged.

## Super (Windows) key

Super is Cmd to macOS. All of these use a *real* Super press:

| You press | Karabiner sends | Result |
|---|---|---|
| tap Super (under 250 ms, no other input) | Cmd+Space | Spotlight |
| Super+Left / Right | Ctrl+Opt+Left / Right | Rectangle: left / right half |
| Super+Up | Ctrl+Opt+Return | Rectangle: maximize |
| Super+Down | Ctrl+Opt+Delete | Rectangle: restore (see known-issues) |
| Super+Shift+Left / Right | Ctrl+Opt+Cmd+Left / Right | Rectangle: previous / next display |
| Super+L | Ctrl+Cmd+Q | Lock screen |
| Print Screen | Cmd+Shift+5 | Screenshot UI |
| Super+Shift+S | Ctrl+Cmd+Shift+4 | Area screenshot to clipboard |
| Super+drag / Super+right-drag | (mouse) | Easy Move+Resize moves / resizes |

Only the *left* Super key taps to Spotlight. Rectangle's shortcuts must stay at its defaults (Ctrl+Opt+arrows,
Return, Delete); if you change them in Rectangle, change this table and the Karabiner rule together.

## Mouse buttons (and why it is wired this way)

Ctrl+click opens links in terminals and browser tabs (as on Linux), but a real Super+click is Easy Move+Resize's
trigger. Both would otherwise arrive as Cmd+click and collide. So:

1. Super+click (either button) -> **Cmd+Ctrl+Opt**+click. Only this rule produces that chord.
2. Easy Move+Resize is set to Cmd+Ctrl+Opt (`ModifierFlags = "CMD,CTRL,ALT"`), so it only reacts to (1).
3. Ctrl+click -> plain Cmd+click, which herdr/terminals treat as "open link".

**Karabiner only remaps pointing devices that are enabled in `devices[]`.** The Logitech USB receiver
(1133:50504) is enabled. **Do not enable the built-in trackpad**: doing so made it unresponsive. On the trackpad,
Ctrl+click is therefore still macOS's right-click. `check-config.py` enforces both.

## Scroll over the tab strip (Hammerspoon)

`scrolltabs.lua` listens for scroll events. When Chrome (or Brave) is frontmost, not fullscreen, and the pointer is
in the top 40 points of its window, it swallows the scroll and sends Ctrl+Tab / Ctrl+Shift+Tab instead.
`scrolltabs_logic.lua` is pure logic (hit test + accumulator) with luajit tests.

Tunables at the top of `scrolltabs.lua`: `TAB_STRIP_HEIGHT` (40), `POINTS_PER_TAB` (30, trackpad sensitivity),
`IDLE_RESET` (0.4 s), `INVERT` (false = scroll down goes to the next tab, like Chrome on Linux). Max 3 tabs per event.
The sign convention assumes natural scrolling is **off**. With Ctrl held it steps aside (see the next section).

## Ctrl+scroll zoom (Hammerspoon)

Linux zooms a page on Ctrl+scroll. Chrome on macOS has **no wheel zoom at all**: tested 2026-12-04, neither Ctrl+scroll
nor Cmd+scroll does anything (only Figma zooms, because the page handles the wheel itself). So rewriting modifier
flags cannot work. Instead `scrollzoom.lua` swallows Ctrl+scroll and presses **Cmd+=** (scroll up, zoom in) or
**Cmd+-** (scroll down, zoom out): the same discrete steps as the keyboard, which is also what Chrome on Linux does.

- Only when Ctrl is held alone (not with Cmd/Alt/Shift) and the frontmost app is in `ZOOM_APPS` (Chrome, Brave, Edge,
  Firefox, Safari, Arc). Other apps get the plain event, because an unhandled Cmd+= makes macOS beep on every notch.
- Not on browser tabs whose title contains an entry of `PASSTHROUGH_TITLES` (default `Figma`): those pages zoom
  their canvas on Ctrl+scroll themselves and would lose cursor-centered zoom if the scroll became keystrokes.
- The keystrokes are posted by Hammerspoon directly, so Karabiner never sees them (no Ctrl->Cmd double mapping).
- `scrollzoom_logic.lua` is pure logic (modifier check, title match, accumulator) with luajit tests. It reuses the
  accumulator from `scrolltabs_logic.lua`; at most 3 zoom steps per event, `POINTS_PER_STEP` (40) sets trackpad speed.
- `init.lua` also runs a 5-second watchdog that restarts either tap if macOS switched it off. macOS does that when
  Hammerspoon stalls briefly; a slow Accessibility call to Chrome was enough while this was being built.

## How to change things

**Add a Ctrl shortcut for all GUI apps.** Add the key code to the right group in `karabiner.json` (A if VS Code/Cursor
should also get it, B if they should be skipped), or let a new `Ctrl+X` rule precede the catch-all for special output.
Then update the group lists in `karabiner/check-config.py` (`GROUP_A`/`GROUP_W`/`GROUP_B`/`DEDICATED`) so the checker
agrees.

**Skip an app.** Add its bundle ID regex to the `frontmost_application_unless` list of every catch-all group (and to
`TERMINALS` in `check-config.py` if it is a terminal). Find a bundle ID with
`osascript -e 'id of app "Name"'`.

**Edit in the GUI instead.** Fine: Karabiner rewrites `~/.config/karabiner/karabiner.json`. Copy it back:
`cp ~/.config/karabiner/karabiner.json ~/dotfiles/mac/karabiner/karabiner.json`, then run the checks and commit.

**Push repo edits to the live config.** `mac/link-mac.sh` copies the repo file over the live one (backing up a
differing live file). `karabiner.json` is *copied*, not symlinked, because the GUI replaces a symlink and edits through
one did not trigger a reload.

**Retune scrolling / add a browser.** Edit the constants or the `BROWSERS` table in `hammerspoon/scrolltabs.lua`, then
reload (below). For Ctrl+scroll zoom: add a bundle ID to `ZOOM_APPS`, or a title fragment to `PASSTHROUGH_TITLES`, in
`hammerspoon/scrollzoom.lua`.

## Checks and debugging

| What | Command |
|---|---|
| Karabiner config structure | `python3 -I mac/karabiner/check-config.py mac/karabiner/karabiner.json` (prints `ok`) |
| Karabiner's own lint | extract the rules to a `{"title":..,"rules":[..]}` file, then `/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli --lint-complex-modifications FILE` |
| Config loads | `/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli --list-profile-names` |
| Connected devices (and IDs) | `/Applications/Karabiner-Elements.app/Contents/Helpers/karabiner_cli --list-connected-devices` |
| Watch what a key really sends | Karabiner-EventViewer app |
| Karabiner logs | `/var/log/karabiner/core_service.log`, `~/.local/share/karabiner/log/console_user_server.log` (look for `Load .../karabiner.json`) |
| Scroll logic tests | `luajit mac/hammerspoon/scrolltabs_logic_test.lua` and `luajit mac/hammerspoon/scrollzoom_logic_test.lua` (from the repo root) |
| link script test | `bash mac/test/test-link-mac.sh` (uses a throwaway `$HOME`) |
| Reload Hammerspoon | `hs -t 5 -c 'hs.reload()'` then `hs -t 5 -c 'print(scrollTabs.isRunning(), scrollZoom.isRunning())'` |
| Easy Move+Resize chord | `defaults read userPrefs ModifierFlags` |

Always give `hs` a timeout (`-t 5`): without it the client hangs forever when Hammerspoon is not answering.
After granting Hammerspoon Accessibility, reload it, or its scroll tap stays silently disabled.

## Backups and recovery

- `link-mac.sh` backs up anything it replaces to `~/.config/mac-dotfiles-backup/<timestamp>-<pid>/...`.
- Karabiner keeps its own history in `~/.config/karabiner/automatic_backups/`.
- The original, pre-change config is in git: `git show 42ee23a:mac/karabiner/karabiner.json`.
- **If the keyboard misbehaves**: quit Karabiner-Elements from its menu-bar icon (remaps stop immediately), or restore
  the original with `git show 42ee23a:mac/karabiner/karabiner.json > ~/.config/karabiner/karabiner.json`.
- **If the trackpad stops working**: check `devices[]` for a pointing-device entry other than the Logitech mouse,
  remove it and trigger a reload (a GUI toggle or a Karabiner restart); the trackpad recovered once Karabiner released it.

## Verification record (hand-tested 2026-12-03)

Verified by hand: Chrome Ctrl+C/V/T, Ctrl+H/J/U, Ctrl+Shift+I, Ctrl+Shift+Tab, wheel tab-scroll; TextEdit shortcuts
and Ctrl+H not hiding the app; VS Code Ctrl chords reaching the vim extension; terminal Ctrl+C (SIGINT), Ctrl+W and
Alt+B/F pass-through, Ctrl+Shift+V paste; Super+Left/Right/Up, Super+Down on a maximized window, Super+L,
Super tap -> Spotlight, Super+drag, Print Screen, Super+Shift+S; Ctrl+click opening a link in herdr; no repeating
streams in EventViewer for Ctrl+C and Super+Left. Verified 2026-12-04: Ctrl+scroll zoom in Chrome.

Also verified by hand 2026-12-07: terminal Ctrl+Shift+T, Ctrl+Shift+F and Ctrl+PgUp/PgDn (tab switching).

**herdr keyboard unification (2026-12-07, not yet hand-tested on the Mac):** the herdr results above (Ctrl+Shift+T/F, Ctrl+PgUp/PgDn,
Ctrl+W/Alt+B/F pass-through, Ctrl+Shift+V) were verified with the old Cmd-translation and must be re-checked now that herdr gets the raw
chords. Checklist: Ctrl+Shift+T/W/N/F/C/V, Ctrl+PgUp/PgDn, Ctrl+1-9 (tabs), Alt+1-9 (spaces), Alt+h/j/k/l and Alt+arrows (focus panes),
Ctrl+Left/Right (word jump at a shell prompt, must not move panes), Ctrl+Backspace (delete word), Ctrl+Shift+M (on-screen menu).
Watch for macOS itself grabbing Ctrl+Left/Right/Up/Down (Mission Control "Move left/right a space"): if herdr stops seeing them, turn
those shortcuts off in System Settings > Keyboard > Keyboard Shortcuts > Mission Control.

Inferred, not individually tested: the rest of the terminal layer for other terminals (Ctrl+Shift+W/C/N, Alt+1-9)
shares the verified chords' rule structure and is covered by `check-config.py`; the other catch-all keys share the verified
keys' structure. Not testable here: Super+Shift+Left/Right (needs a second display).
