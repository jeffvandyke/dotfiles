# Herdr

Centralized Herdr customization: what the [Herdr app](https://herdr.dev) window
shows (layouts, keys, mods), the session snapshot/restore script, and the agent
skill. Synced across machines via this repo.

## What's here

```
herdr/
├── app/                    # ~/.config/herdr-app pieces (symlinked, not copied)
│   ├── keys.json           # key bindings, ONE file for Linux and macOS (see "Keys")
│   ├── settings.json       # NOT linked: reference copy of the Mac's (zoom, option-as-alt)
│   ├── programs.json       # program icons (omp)
│   └── mods/               # only mods we wrote or modified:
│       ├── files-md/       #   clone of shipped `files` + Source⇄Markdown preview toggle
│       ├── md-view/        #   floating markdown reader (opened from files-md)
│       ├── on-screen/      #   clone of shipped `path-menu`, our config.json + editor list
├── bin/rebuild-forks       # generates layout `main-md` + the terminal-id mods from the SHIPPED ones
├── bin/restore-herdr       # re-attach Claude/omp sessions to Herdr terminals after a
│                           #   crash/reboot (herdr-core#13 workaround)
├── skills/SKILL.md         # the `herdr` agent skill: quick recipes + rules, links to the live manuals
└── link-herdr.sh           # one-shot setup, see below
```

**Deliberately not tracked:**

- **`spaces-flat`** (a one-line fork of `spaces` that stopped worktree spaces nesting under their repo's space):
  dropped 2026-12-07 to avoid carrying a fork of a shipped mod. Restore it from git history (`f90c0b3`) if the nesting
  gets in the way.
- **Shipped mods and layouts** (`spaces`, `agents`, `tabs`, `win98`,
  `machine-add`, `workspace-*`, `terminals-bar/-pane`, `menu`, `prompt`,
  `confirm`, `help`, `toast`, `picker`, `peek`, `pane`, `worktree`, `files`,
  `changes`, `new-menu`, layouts `main`/`terminals`/`win98`, both themes): the
  app ships them; a fresh install recreates them. Tracking them would churn the
  repo on every Herdr update. Verified against the app binary, which embeds
  their source.
- **`tmux-prefix`** mod and the `ctrl-b` key entries that reference it: fetched
  from upstream, not ours; grab it again on a new machine if wanted.
- Generated/runtime files: `gpui-kit.d.ts`, `jsconfig.json` (rewritten by the
  app per mod), `data/`, `shared.json`, `installed.json`, `view.json`,
  `windows.json`, `telemetry/`, `frame/`, `icons/`.
- Layout **click state** (`layouts/.state/`): per-machine, don't merge.

## Fresh machine setup

1. Install Herdr (app + core) and start the app once so `~/.config/herdr-app`
   exists with its shipped mods/layouts. Linux: download the release for your
   distro; `herdr-core` (`hc`) and `herdr-app` land in `~/.local/bin`.
2. Clone this repo:
   ```sh
   git clone git@github.com:jeffvandyke/dotfiles.git ~/dotfiles
   ```
3. Link the customizations:
   ```sh
   ~/dotfiles/herdr/link-herdr.sh
   ```
   Existing personal files are moved to
   `~/.config/herdr-app/.backup-pre-dotfiles/<timestamp>/` first, then symlinked.
4. Restart the Herdr app, then verify:
   ```sh
   herdr-app status        # "errors" must be empty
   herdr-app ls            # spaces/tabs render with the main-md layout
   ```
5. Session restore (macOS; the launchd plist is written by the script):
   ```sh
   restore-herdr install --auto   # snapshot every minute + auto-restore
   ```
   Linux: no launchd — run `restore-herdr tick --auto` from a systemd user
   timer (`OnUnitActiveSec=60`) or a crontab line instead.
6. Agent skill: `link-herdr.sh` symlinks `skills/` into `~/.omp/agent/skills/herdr`, `~/.agents/skills/herdr` (omp on
   Linux) and `~/.claude/skills/herdr`. It is deliberately short: the quick recipes plus rules, and it points at
   `hc --skill` / `herdr-app --skill` for the live manuals. `agent-workflow` no longer carries its own copy.

## Layout and forks: generated, not cloned

Herdr never updates a clone, so we don't keep copies in git. `bin/rebuild-forks` (run by `link-herdr.sh`) builds, from the
shipped files of the installed Herdr version, into `~/.config/herdr-app`:

- `mods/sheet-side-ids` (shipped `sheet-side`) and `mods/sheet-pane-ids` (shipped `sheet-pane`): the same mods plus a copyable
  **terminal-id chip** on each agent row, helper row and pane header. Click it to copy the id (`t60`) to tell another agent
  which session you mean.
- `layouts/main-md.json` (shipped `main`) with those two mods swapped in. Switch with `herdr-app do layout.switch --name main-md`.

Our edits are exact anchor lines plus inserted text, listed in the script. After a Herdr upgrade run `bin/rebuild-forks`
(it also runs `herdr-app check`) and `herdr-app status`. If upstream changed or removed an anchor, the script stops, names it,
and changes nothing; fix the anchor in the script. Generated files are not tracked, so each machine matches its own Herdr version.

`mods/files-md` + `md-view` (markdown preview toggle in the Files panel) are still the old 0.1.15 clone and the generated layout
does not use them yet; they come back as a patch of the shipped `files` mod.

## Keys: one file, Linux chords everywhere

`app/keys.json` is the same on Linux and macOS: `ctrl-shift-*` for app actions (new tab/space, splits, zoom, copy/paste),
`alt-h/j/k/l` (and alt-arrows) to move between panes, `alt-1..9` for spaces, `ctrl-1..9` for tabs, `ctrl-alt-c` / `ctrl-alt-o`
for a Claude / omp tab, `ctrl-shift-m` for the on-screen path menu. Nothing Cmd-based: on the Mac, Karabiner (`mac/karabiner`)
deliberately passes herdr's keyboard through untouched, and herdr's `option_as_alt` setting
must be `"on"` in `~/.config/herdr-app/settings.json` on the Mac (see `app/settings.json`; settings are per machine, so
they are not linked) so Alt+h/j/k/l arrive as Alt. Details and the hand-test checklist: `mac/docs/how-it-works.md`.

Changing a chord that Karabiner also handles (Ctrl+Arrow, Ctrl+Backspace, the terminal layer) means checking both places.
`ctrl-shift-r` opens the `revive` mod, which is a separate install on Linux; on a machine without it the key only shows an error.

## Keeping machines in sync

Everything is a symlink back into this repo, so `git pull` updates all of it;
the app hot-reloads mods/keys/layouts on save. After editing a mod:

```sh
herdr-app check ~/.config/herdr-app/mods/<name>
herdr-app status
```

After a Herdr upgrade: `herdr/bin/rebuild-forks`, then `herdr-app status` (see "Layout and forks").
