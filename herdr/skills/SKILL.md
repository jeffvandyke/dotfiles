---
name: herdr
description: Open, show or arrange Herdr tabs, spaces and splits, or start an agent (claude, omp) in a new visible Herdr tab. Use when asked to "open a tab", "spawn an agent in Herdr", "new space for <repo>", or to run something the user can watch. Also for starting, messaging, waiting on, reading or cleaning up other agents or terminals (hc / herdr-core), or changing what the Herdr window shows (layouts, keys, mods).
---

# Herdr: show things in the user's window

Herdr is two CLIs, the same on Linux and macOS. Pick by what is needed:

- `herdr-app` changes what the user **sees**: spaces, tabs, splits, layouts, keys, mods. A new visible tab is `herdr-app do tab.new`.
- `hc` (herdr-core) runs and talks to **terminals**: `hc run`, `hc send`, `hc read`, `hc wait`. `hc run` alone makes no visible tab.

This page is only the quick path. Both manuals ship with the installed binaries and change with each release, so read the one you need before anything it covers:

```sh
hc --skill           # terminals and agents
herdr-app --skill    # the app window
```

- **`hc --skill`** (long): delegating a task (templates, roles), talking to a terminal and waiting on results, running programs (including slow commands without blocking yourself), other machines and files, status, recovery and cleanup. `hc <command> --help` has exact arguments.
- **`herdr-app --skill`** (long): inspecting the window before acting, showing something the user asked for, customizing layouts, keys and mods, problems and safety. `herdr-app commands` lists every command with its arguments.

## Rules that apply every time

- **Never steal the user's focus.** They may be typing or reading in another tab. Pass `--focus false` to `herdr-app do tab.new` and `space.new`, unless they asked to be taken there. Don't call `agent.focus`, `pane.focus`, `terminal.show`, `*.select` or `*.next/prev` otherwise. `terminal.open` and `pane.split` have no focus option, so for a background agent use `tab.new --focus false`.
- Never launch bare `herdr-app` (it opens a window). Never stop or restart the app or core (`hc server stop|restart`): it affects every terminal.
- Only clean up terminals you started (`hc kill <t>; hc rm <t>`). `hc ls` includes the user's other live work.
- A `blocked` terminal needs a person's decision: read its screen and ask. Don't use `send --force` to get past a permission prompt.
- Don't push, publish, open PRs or run migrations from a child agent without asking.
- After changing a mod: `herdr-app check <mod-dir>`, then `herdr-app status`.

## Open a tab with an agent

1. Look first: `herdr-app ls` (spaces > tabs > terminals, with IDs).
2. Create it. Always give a `--name`; `--argv` is a JSON array; `--task` is the first message, so put the job there and don't send it afterwards.

```sh
herdr-app do tab.new --name "fix login" --folder ~/projects/app --argv '["claude"]' --task "Look at the login bug" --focus false
herdr-app do tab.new --name "docs" --folder ~/projects/app --argv '["omp"]' --task "Update the README" --focus false
```

3. It prints the new IDs (`{"pane": ..., "terminal": ...}`) or `{"error": ...}`. Read the result, then run `herdr-app ls` to confirm. Name the new terminal id in your report.

- `--folder` defaults to the focused terminal's folder. `--space <id>` picks another space (IDs from `ls`).
- Arguments: `name space folder argv task mod props focus`. Unknown names fail and list the valid ones.
- New space for a repo: `herdr-app do space.new --name api --folder /path/to/api --argv '["claude"]' --task "..." --focus false`.
- Split: `herdr-app do pane.split --direction right --pane <pane id from ls>`.
- Use IDs from `ls`. `$HC_TERMINAL_ID` is your own terminal, not a pane ID.

## After it starts

Use `hc` for the agent itself: `hc ls`, `hc read <t>`, `hc send <t> "text"`, `hc wait <t>`, `hc interrupt <t>`. Give each child an exact scope and its worktree path, tell it not to start more agents, and have it report with `hc send $HC_TERMINAL_ID` when done or stuck. Read its output before reporting success.

## Raw keyboard input (slash commands, shell input, dialogs)

`hc send` wraps the text for the receiving agent as `<hc from="t57">…</hc>`. An agent reads that as a message, so a
bare `/exit`, a `/goal ...` slash command or a shell command is **not** interpreted: omp treated `/exit` as a chat
message and started working on it. Use `hc send` only to talk to an agent.

To type something the program must interpret literally, press the keys with `hc keys <t> <key>...`, one key per
argument, ending in `enter` (`hc keys t60 / e x i t enter`; also `esc`, `ctrl+c`, `down`). Typed text goes in
character by character, so keep it short. For a long command, start a shell tab and run it with `hc run`, or use
`herdr-app do tab.new --argv`. Check `hc read <t>` afterward, and `hc interrupt <t>` first if the agent is mid-turn.
