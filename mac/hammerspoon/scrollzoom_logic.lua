-- Pure logic for Ctrl+scroll zoom. No Hammerspoon APIs here so it runs under plain luajit.
local tabs = require("scrolltabs_logic")

local M = {}

-- True when Ctrl is held with no Cmd/Alt/Shift. `flags` is the table from event:getFlags()
-- (keys ctrl, cmd, alt, shift, fn, capslock). Caps Lock and Fn are ignored.
function M.ctrlOnly(flags)
  return flags.ctrl == true and not (flags.cmd or flags.alt or flags.shift)
end

-- True when `title` contains any of `patterns`, as case-insensitive plain text (not Lua patterns).
function M.titleMatches(title, patterns)
  if not title then return false end
  local t = title:lower()
  for _, p in ipairs(patterns) do
    if t:find(p:lower(), 1, true) then return true end
  end
  return false
end

-- Scroll deltas -> whole zoom steps. With natural scrolling off, scrolling UP is positive units:
-- add(units) > 0 = zoom in that many steps, < 0 = zoom out. At most 3 steps per event; the excess is dropped.
function M.newZoomAccumulator()
  return tabs.newAccumulator({ invert = true, maxSteps = 3 })
end

-- The key pressed with Cmd for a step direction: Cmd+= zooms in, Cmd+- zooms out.
function M.keyFor(steps)
  return steps > 0 and "=" or "-"
end

return M
