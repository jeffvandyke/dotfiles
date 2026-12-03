-- Run: luajit mac/hammerspoon/scrolltabs_logic_test.lua   (from the repo root)
package.path = "mac/hammerspoon/?.lua;" .. package.path
local logic = require("scrolltabs_logic")

local function eq(got, want, label)
  if got ~= want then
    error(string.format("%s: got %s, want %s", label, tostring(got), tostring(want)), 2)
  end
end

-- inTabStrip: band of height h at the top of the frame
local frame = { x = 100, y = 50, w = 800, h = 600 }
eq(logic.inTabStrip(frame, 500, 60, 40), true, "inside band")
eq(logic.inTabStrip(frame, 100, 50, 40), true, "top-left corner is inside")
eq(logic.inTabStrip(frame, 900, 90, 40), true, "bottom-right of band is inside")
eq(logic.inTabStrip(frame, 500, 91, 40), false, "just below band")
eq(logic.inTabStrip(frame, 500, 49, 40), false, "above window")
eq(logic.inTabStrip(frame, 99, 60, 40), false, "left of window")
eq(logic.inTabStrip(frame, 901, 60, 40), false, "right of window")

-- accumulator, default direction: scrolling down (negative units) => next tab (+1)
local acc = logic.newAccumulator({})
eq(acc.add(-1), 1, "one notch down = next tab")
eq(acc.add(1), -1, "one notch up = previous tab")
eq(acc.add(0), 0, "zero is nothing")

-- fractional (trackpad) deltas accumulate and carry the remainder
acc = logic.newAccumulator({})
eq(acc.add(-0.4), 0, "0.4")
eq(acc.add(-0.4), 0, "0.8")
eq(acc.add(-0.4), 1, "1.2 -> one step")
eq(acc.add(-0.8), 1, "0.2 + 0.8 = 1.0 -> one step")

-- invert flips direction
acc = logic.newAccumulator({ invert = true })
eq(acc.add(-1), -1, "inverted: down = previous")
eq(acc.add(1), 1, "inverted: up = next")

-- cap per event; excess is discarded, not queued
acc = logic.newAccumulator({ maxSteps = 3 })
eq(acc.add(-10), 3, "capped at +3")
eq(acc.add(0), 0, "nothing queued after cap")
eq(acc.add(10), -3, "capped at -3")

-- reset drops a partial scroll
acc = logic.newAccumulator({})
acc.add(-0.9)
acc.reset()
eq(acc.add(-0.2), 0, "after reset the 0.9 is gone")

print("ok")
