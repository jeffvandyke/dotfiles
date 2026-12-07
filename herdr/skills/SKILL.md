---
name: herdr
description: Use when starting, messaging, waiting on, reading, or cleaning up other agents or terminals in herdr (hc / herdr-core), or when changing what the herdr app window shows (spaces, tabs, panes, layouts, mods, herdr-app). Not for ticket triage (use fanout).
---

# herdr: agents, terminals, and the app window

Herdr here means **herdr-core** (`hc`) plus **Herdr.app** (`herdr-app`). It is NOT the older `herdr` CLI.

The manuals are the source of truth and ship with the installed binaries. Read them before acting, because the exact arguments can change between versions:

```sh
hc --skill          # terminals, agents, delegation, waiting, cleanup, recovery
herdr-app --skill   # app window: spaces, tabs, panes, layouts, mods
```

Your own terminal address is `$HC_TERMINAL_ID`. It is not a pane ID.

## Which tool to use

- **Agents and programs** (start, send, read, wait, kill): `hc`.
- **What the person sees** (new space or tab, split, focus, layout): `herdr-app do ...`. Use it only when the person should see the change. Otherwise use `hc --bg`.
- **Inspect first**: `hc ls`, `hc get <t>`, `herdr-app ls`, `herdr-app status`.

## Rules that apply every time

- **Never steal the person's focus.** They may be typing or reading in another tab. Always pass `--focus false` to `herdr-app do tab.new` and `space.new`: tested 2026-12-07, it leaves the shown space, tab and focused pane unchanged. Do not call `agent.focus`, `pane.focus`, `terminal.show`, `*.select` or `*.next/prev` unless the person asked to be taken there. `terminal.open` and `pane.split` have no focus option, so for a background agent use `tab.new --focus false`, not those. Herdr itself posts a click-to-go toast and a sound when a terminal finishes or blocks while the person isn't looking; a new agent gets no such toast (no CLI command for one was found), so name the new terminal id (e.g. `t5p`) in your report instead.
- Only clean up terminals you started: `hc kill <t>; hc rm <t>`. `hc ls` includes the person's other live work.
- Never `hc server stop|restart` or stop/restart the Herdr app unless the person asks. It affects every terminal.
- A `blocked` terminal needs a person's decision. Read its screen and ask. Do not use `send --force` to get past a permission prompt.
- Launch agents interactively (`hc run --bg --name <key> --cwd <path> claude "<task>"`), never in one-shot print mode, so they stay watchable.
- Give each child an exact scope, its worktree path, "do not start more agents", and "report with `hc send $HC_TERMINAL_ID` when done or stuck". Long output goes to a file, and the path is sent.
- Check results, not just "done": read the output before reporting success.
- Don't publish, push, open PRs, or run migrations from a child without asking.
- Mods are trusted JavaScript. After any mod change, run `herdr-app check <mod-dir>`, then `herdr-app status`, then `herdr-app shot`.

## Editing mods: lessons from the markdown-preview build (2026-11)

Changing what the window shows (e.g. Files panel preview modes) follows this recipe:

1. `herdr-app do mod.clone '{"name":"files","as":"files-x"}'` and `layout.clone` — shipped mods/layouts are read-only and replaced every start. Patch the cloned layout's `content.mod` references to the clone.
2. Read `gpui-kit.d.ts` and `herdr.d.ts` in the app home first; import locations are unintuitive (`openOverlay`/`closeOverlay` from `herdr`, `TextView` from `gpui-base`).
3. After every save: `herdr-app check <mod-dir>` AND `herdr-app status` — check renders only the initial tree; broken click handlers appear only as runtime errors or silent no-ops. A `*.error` file or an `errors` array entry means the last good render is stale.
4. Verify visually with `herdr-app shot file.png` (window-relative pixels; window origin from System Events; retina 2x + settings zoom affect click math).

Traps that cost real time:

- A closing overlay cannot reopen itself: its tasks die with it. Resize = close + reopen must be driven by a mod that survives (or the user clicks again).
- `setShared` is for cross-mod communication, and it's expensive and fragile: it throws inside click handlers (killing the rest of the handler — the button silently "does nothing") and it re-renders **every** mod in the window, which on a busy layout costs seconds. Per-copy UI state belongs on `this.*`; per-mod persistence that survives restarts belongs in `localStorage` (namespaced to the mod copy, no repaint). Rule: flip local state + `cx.notify()` on the click path, persist via `setShared` only in `cx.spawn` after, and only when other mods must see it. Never edit `shared.json` externally — Herdr writes it atomically and a manual edit races its snapshot.
- `"transparent"` is not a color; use `.when(cond, el => el.bg(t.selected))`.
- Synthetic clicks (cliclick, System Events) are unreliable against GPUI hit-testing — some buttons fire, some don't, coordinate math (2x retina × window offset × zoom) is fragile. When a handler misbehaves, ask the person to click and report; one question beats an hour of click archaeology.
- Live examples of the patterns: `~/.config/herdr-app/mods/files-md/main.js` (in-panel Source⇄Preview toggle, mode persisted off the click path) and `mods/md-view/` (floating `TextView.markdown` popup, size steps as width/height shares of the window).
