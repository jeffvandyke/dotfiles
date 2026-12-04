-- Run: luajit mac/hammerspoon/scrollzoom_logic_test.lua   (from the repo root)
package.path = "mac/hammerspoon/?.lua;" .. package.path
local logic = require("scrollzoom_logic")

local function eq(got, want, label)
  if got ~= want then
    error(string.format("%s: got %s, want %s", label, tostring(got), tostring(want)), 2)
  end
end

-- ctrlOnly: Ctrl held with no Cmd/Alt/Shift (Caps Lock and Fn are ignored)
eq(logic.ctrlOnly({ ctrl = true }), true, "ctrl alone")
eq(logic.ctrlOnly({ ctrl = true, capslock = true }), true, "ctrl + caps lock")
eq(logic.ctrlOnly({ ctrl = true, fn = true }), true, "ctrl + fn")
eq(logic.ctrlOnly({}), false, "no modifiers")
eq(logic.ctrlOnly({ cmd = true }), false, "cmd alone")
eq(logic.ctrlOnly({ ctrl = true, cmd = true }), false, "ctrl+cmd")
eq(logic.ctrlOnly({ ctrl = true, alt = true }), false, "ctrl+alt")
eq(logic.ctrlOnly({ ctrl = true, shift = true }), false, "ctrl+shift")

-- titleMatches: case-insensitive plain substring against any pattern
local pats = { "Figma", "Google Maps" }
eq(logic.titleMatches("Shoppable Blog – Figma - Google Chrome", pats), true, "figma in title")
eq(logic.titleMatches("design in FIGMA", pats), true, "case-insensitive")
eq(logic.titleMatches("Google Maps", pats), true, "second pattern")
eq(logic.titleMatches("Example Domain", pats), false, "no match")
eq(logic.titleMatches(nil, pats), false, "nil title")
eq(logic.titleMatches("anything", {}), false, "empty pattern list")
eq(logic.titleMatches("a.b", { "a.b" }), true, "pattern is plain text, not a Lua pattern")
eq(logic.titleMatches("axb", { "a.b" }), false, "dot is not a wildcard")

-- newZoomAccumulator: scrolling UP (positive units, natural scrolling off) = zoom in (+steps)
local acc = logic.newZoomAccumulator()
eq(acc.add(1), 1, "one notch up = zoom in")
eq(acc.add(-1), -1, "one notch down = zoom out")
eq(acc.add(0), 0, "zero is nothing")

-- trackpad fractions accumulate
acc = logic.newZoomAccumulator()
eq(acc.add(0.4), 0, "0.4")
eq(acc.add(0.4), 0, "0.8")
eq(acc.add(0.4), 1, "1.2 -> one step")

-- a flick cannot fire more than 3 zoom steps per event
acc = logic.newZoomAccumulator()
eq(acc.add(10), 3, "capped at +3")
eq(acc.add(-10), -3, "capped at -3")

-- keyFor: which Cmd key a step direction presses
eq(logic.keyFor(1), "=", "zoom in key")
eq(logic.keyFor(-1), "-", "zoom out key")

print("ok")
