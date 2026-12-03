-- Pure logic for scroll-to-switch-tabs. No Hammerspoon APIs here so it runs under plain luajit.
local M = {}

-- True when (x, y) is inside the horizontal band of height h at the top of frame {x, y, w, h}.
function M.inTabStrip(frame, x, y, h)
  return x >= frame.x and x <= frame.x + frame.w
     and y >= frame.y and y <= frame.y + h
end

-- Turns scroll deltas into whole tab steps.
-- add(units) returns a signed integer: > 0 = go to next tab N times, < 0 = previous tab N times.
-- `units` follows the OS scroll sign: with natural scrolling off, scrolling DOWN is negative.
-- Default direction matches Chrome on Linux (scroll down = next tab); opts.invert flips it.
-- opts.maxSteps caps steps per event (default 3); the excess is discarded, not queued.
function M.newAccumulator(opts)
  local invert = opts.invert or false
  local maxSteps = opts.maxSteps or 3
  local acc = 0
  local self = {}

  function self.add(units)
    acc = acc + (invert and units or -units)
    local steps = 0
    while acc >= 1 do acc = acc - 1; steps = steps + 1 end
    while acc <= -1 do acc = acc + 1; steps = steps - 1 end
    if steps > maxSteps then steps = maxSteps elseif steps < -maxSteps then steps = -maxSteps end
    return steps
  end

  function self.reset() acc = 0 end

  return self
end

return M
