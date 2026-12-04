-- Scroll over the Chromium tab strip to switch tabs (Linux/Chrome behavior).
-- Only active when a listed browser is frontmost and the pointer is in the tab-strip band.
local logic = require("scrolltabs_logic")

local M = {}

local BROWSERS = {
  ["com.google.Chrome"] = true,
  ["com.brave.Browser"] = true,  -- harmless until Brave is installed
}
local TAB_STRIP_HEIGHT = 40   -- points from the top of the window (Chrome's strip is ~40pt)
local POINTS_PER_TAB = 30     -- trackpad/pixel scroll distance per tab
local IDLE_RESET = 0.4        -- seconds without scrolling before a partial scroll is dropped
local INVERT = false          -- true = scroll down goes to the previous tab

local P = hs.eventtap.event.properties
local acc = logic.newAccumulator({ invert = INVERT, maxSteps = 3 })
local lastScroll = 0

local function unitsFrom(e)
  if e:getProperty(P.scrollWheelEventIsContinuous) == 1 then
    return e:getProperty(P.scrollWheelEventPointDeltaAxis1) / POINTS_PER_TAB
  end
  return e:getProperty(P.scrollWheelEventDeltaAxis1)
end

local function handle(e)
  if e:getFlags().ctrl then return false end  -- Ctrl+scroll is zoom (scrollzoom.lua), even over the tab strip
  local app = hs.application.frontmostApplication()
  if not app or not BROWSERS[app:bundleID()] then return false end
  local win = app:focusedWindow()
  if not win or win:isFullScreen() then return false end
  local pos = hs.mouse.absolutePosition()
  if not logic.inTabStrip(win:frame(), pos.x, pos.y, TAB_STRIP_HEIGHT) then
    acc.reset()
    return false
  end
  local now = hs.timer.secondsSinceEpoch()
  if now - lastScroll > IDLE_RESET then acc.reset() end
  lastScroll = now
  local steps = acc.add(unitsFrom(e))
  for _ = 1, math.abs(steps) do
    if steps > 0 then
      hs.eventtap.keyStroke({ "ctrl" }, "tab", 0)
    else
      hs.eventtap.keyStroke({ "ctrl", "shift" }, "tab", 0)
    end
  end
  return true  -- swallow the scroll so the page behind the tab strip doesn't also scroll
end

local tap = hs.eventtap.new({ hs.eventtap.event.types.scrollWheel }, handle)

function M.start() tap:start() end
function M.stop() tap:stop() end
function M.isRunning() return tap:isEnabled() end

return M
