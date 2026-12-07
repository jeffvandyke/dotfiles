#!/usr/bin/env python3
"""Structural checks for mac/karabiner/karabiner.json (stdlib only).

Usage: python3 -I check-config.py path/to/karabiner.json
Prints 'ok' and exits 0 when every check passes; otherwise prints FAIL lines and exits 1.
"""
import json
import sys

TERMINALS = [
    r"^com\.apple\.Terminal$", r"^com\.googlecode\.iterm2$", r"^co\.zeit\.hyperterm$",
    r"^co\.zeit\.hyper$", r"^io\.alacritty$", r"^net\.kovidgoyal\.kitty$", r"^dev\.herdr\.app$",
]
HERDR = r"^dev\.herdr\.app$"
# herdr speaks Linux chords natively (herdr/app/keys.json), so the terminal layer must not translate for it.
TERMINAL_LAYER = [t for t in TERMINALS if t != HERDR]
VSCODE = r"^com\.microsoft\.VSCode$"
CURSOR = r"^com\.todesktop\.230313mzl4w4u92$"
GROUP_A = list("cvxzat")
GROUP_W = ["w"]
GROUP_B = list("snfgbidekopq") + [
    "comma", "period", "slash", "semicolon", "quote",
    "open_bracket", "close_bracket", "backslash", "hyphen", "equal_sign",
]
DEDICATED = set("ylrhju") | set("123456789")  # keys with their own rules; never in the catch-all
EMR_CHORD = {"left_command", "left_control", "left_option"}

R_EXC = "Browsers: Ctrl+H/J/U and Ctrl+Shift+I => Cmd equivalents"
R_A = "Ctrl+key => Cmd+key (catch-all A: c v x z a t)"
R_W = "Ctrl+W => Cmd+W (catch-all W; not in Cursor)"
R_B = "Ctrl+key => Cmd+key (catch-all B: not in VS Code/Cursor)"
R_TERM_KEYS = "Terminals: Ctrl+Shift+C/V/T/W/N/F => Cmd+C/V/T/W/N/F"
R_TERM_PG = "Terminals: Ctrl+PgUp/PgDn => previous/next tab"
R_TERM_ALT = "Terminals: Alt+1-9 => Cmd+1-9 (select tab)"
R_CTRL_ARROW = "Ctrl + Arrow Keys to Option + Arrow Keys"
R_CTRL_SHIFT_ARROW = "Ctrl + Shift + Arrow Keys to Option + Shift + Arrow Keys"
R_CTRL_BS = "Ctrl + BS/Del Keys to Option + BS/Del Keys"
R_TAP = "Super tap => Spotlight"
R_TILE = "Super+arrows => Rectangle (Ctrl+Opt+...)"
R_SYS = "Super+L => lock screen; Print Screen / Super+Shift+S => screenshots"
R_CLICK = "Super+click => Cmd+Ctrl+Opt+click (Easy Move+Resize chord)"
R_CTRLCLICK = "Ctrl+Left Click => Cmd+Left Click (select multiple items)"
REQUIRED = [R_EXC, R_A, R_W, R_B, R_TERM_KEYS, R_TERM_PG, R_TERM_ALT,
            R_CTRL_ARROW, R_CTRL_SHIFT_ARROW, R_CTRL_BS,
            R_TAP, R_TILE, R_SYS, R_CLICK, R_CTRLCLICK]


def as_list(x):
    return x if isinstance(x, list) else [x]


def main(path):
    failures = []

    def fail(msg):
        failures.append("FAIL: " + msg)

    with open(path) as f:
        cfg = json.load(f)
    rules = cfg["profiles"][0]["complex_modifications"]["rules"]
    descs = [r["description"] for r in rules]
    idx = {}
    for i, d in enumerate(descs):
        if d in idx:
            fail("duplicate rule description: " + d)
        idx[d] = i

    missing = [d for d in REQUIRED if d not in idx]
    for d in missing:
        fail("missing rule: " + d)
    if missing:
        print("\n".join(failures))
        return 1

    def rule(desc):
        return rules[idx[desc]]

    # --- catch-all groups -------------------------------------------------
    a_ids = set(rule(R_A)["manipulators"][0]["conditions"][0]["bundle_identifiers"])
    if len(a_ids) < 31:
        fail("catch-all A exclusion list too short: %d" % len(a_ids))
    for t in TERMINALS:
        if t not in a_ids:
            fail("terminal missing from catch-all A exclusions: " + t)
    expect = {R_A: (GROUP_A, a_ids),
              R_W: (GROUP_W, a_ids | {CURSOR}),
              R_B: (GROUP_B, a_ids | {VSCODE, CURSOR})}
    all_catch_keys = set()
    for desc, (keys, ids) in expect.items():
        got = [m["from"]["key_code"] for m in rule(desc)["manipulators"]]
        if sorted(got) != sorted(keys):
            fail("%s keys %s != expected %s" % (desc, sorted(got), sorted(keys)))
        all_catch_keys |= set(got)
        for m in rule(desc)["manipulators"]:
            k = m["from"]["key_code"]
            mods = m["from"]["modifiers"]
            if mods.get("mandatory") != ["control"] or mods.get("optional") != ["any"]:
                fail("%s: from-modifiers wrong for %s" % (desc, k))
            if m["to"] != [{"key_code": k, "modifiers": ["left_command"]}]:
                fail("%s: to wrong for %s" % (desc, k))
            conds = m.get("conditions", [])
            if (len(conds) != 1 or conds[0]["type"] != "frontmost_application_unless"
                    or set(conds[0]["bundle_identifiers"]) != ids):
                fail("%s: conditions wrong for %s" % (desc, k))
    overlap = all_catch_keys & DEDICATED
    if overlap:
        fail("dedicated keys inside catch-all: %s" % sorted(overlap))

    # --- no leftover per-key Ctrl rules outside the catch-all -------------
    catch_descs = {R_A, R_W, R_B}
    for r in rules:
        if r["description"] in catch_descs:
            continue
        for m in r["manipulators"]:
            f = m.get("from", {})
            mand = f.get("modifiers", {}).get("mandatory", [])
            if f.get("key_code") in all_catch_keys and "control" in mand and "shift" not in mand:
                fail("leftover Ctrl+%s rule outside catch-all: %s" % (f["key_code"], r["description"]))

    # --- ordering (first match wins) --------------------------------------
    if not idx[R_EXC] < idx[R_A] < idx[R_W] < idx[R_B]:
        fail("order must be: browser exceptions < catch-all A < W < B")
    if not idx[R_CLICK] < idx[R_CTRLCLICK]:
        fail("Super+click rule must precede the Ctrl+click rule")

    # --- terminal layer ----------------------------------------------------
    for desc in (R_TERM_KEYS, R_TERM_PG, R_TERM_ALT):
        for m in rule(desc)["manipulators"]:
            c = m.get("conditions", [])
            if (len(c) != 1 or c[0]["type"] != "frontmost_application_if"
                    or set(c[0]["bundle_identifiers"]) != set(TERMINAL_LAYER)):
                fail("%s: must be frontmost_application_if exactly TERMINALS minus herdr" % desc)
    keys = sorted(m["from"]["key_code"] for m in rule(R_TERM_KEYS)["manipulators"])
    if keys != sorted("cvtwnf"):
        fail("terminal key layer covers %s" % keys)
    if len(rule(R_TERM_ALT)["manipulators"]) != 9:
        fail("terminal Alt+digit layer must have 9 manipulators")

    # --- herdr gets Ctrl+Arrow / Ctrl+Backspace unchanged (it binds ctrl-left etc. itself) ---
    for desc in (R_CTRL_ARROW, R_CTRL_SHIFT_ARROW, R_CTRL_BS):
        for m in rule(desc)["manipulators"]:
            c = m.get("conditions", [])
            if (len(c) != 1 or c[0]["type"] != "frontmost_application_unless"
                    or c[0]["bundle_identifiers"] != [HERDR]):
                fail("%s: must be frontmost_application_unless herdr" % desc)

    # --- Super+click chord and uniqueness ---------------------------------
    btns = sorted(m["from"]["pointing_button"] for m in rule(R_CLICK)["manipulators"])
    if btns != ["button1", "button2"]:
        fail("Super+click rule must cover button1 and button2, got %s" % btns)
    for m in rule(R_CLICK)["manipulators"]:
        if m["from"]["modifiers"].get("mandatory") != ["command"]:
            fail("Super+click must require command")
        for t in as_list(m["to"]):
            if set(t.get("modifiers", [])) != EMR_CHORD:
                fail("Super+click output chord wrong: %s" % t.get("modifiers"))
    for r in rules:
        if r["description"] == R_CLICK:
            continue
        for m in r["manipulators"]:
            for t in as_list(m.get("to", [])):
                if "pointing_button" in t and EMR_CHORD <= set(t.get("modifiers", [])):
                    fail("another rule produces the Easy Move+Resize chord: " + r["description"])

    # --- Super tap ----------------------------------------------------------
    tap = rule(R_TAP)["manipulators"][0]
    if tap["from"]["key_code"] != "left_command":
        fail("Super tap must be on left_command only")
    if tap["to_if_alone"] != [{"key_code": "spacebar", "modifiers": ["left_command"]}]:
        fail("Super tap must send Cmd+Space")
    if tap["to"] != [{"key_code": "left_command", "lazy": True}]:
        fail("Super tap must keep left_command held lazily")

    # --- pointing devices: the mouse must be modified, the built-in trackpad must not ---
    # Karabiner leaves mice/trackpads alone unless devices[] enables them, and the click
    # rules (Ctrl+click, Super+click) only fire for enabled pointers.
    # Enabling the built-in trackpad ({"is_pointing_device": true} with no ids) made it
    # unresponsive on this Mac (2026-12-03), so it is deliberately left off.
    mouse = {"is_pointing_device": True, "product_id": 50504, "vendor_id": 1133}  # Logitech USB receiver
    trackpad = {"is_pointing_device": True}
    devices = cfg["profiles"][0].get("devices", [])
    if not any(d["identifiers"] == mouse and d.get("ignore") is False for d in devices):
        fail("Logitech mouse not enabled in devices[]: %s" % mouse)
    if any(d["identifiers"] == trackpad and d.get("ignore") is False for d in devices):
        fail("built-in trackpad must not be enabled in devices[] (made it unresponsive)")

    if failures:
        print("\n".join(failures))
        return 1
    print("ok")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
