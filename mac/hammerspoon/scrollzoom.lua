-- Ctrl+scroll zooms the page (Linux behavior). Chrome on macOS has no wheel zoom at all (verified: neither
-- Ctrl+scroll nor Cmd+scroll does anything), so the scroll is turned into Cmd+= / Cmd+- keystrokes, the same zoom
-- steps the keyboard uses. Only in the listed browsers, and not on pages that zoom themselves (e.g. Figma).
local logic = require("scrollzoom_logic")

local M = {}

-- Apps where Cmd+= / Cmd+- is page zoom. Add a bundle ID to extend; `osascript -e 'id of app "Name"'` finds it.
local ZOOM_APPS = {
  ["com.google.Chrome"] = true,
  ["com.brave.Browser"] = true,           -- harmless until Brave is installed
  ["com.microsoft.edgemac"] = true,
  ["org.mozilla.firefox"] = true,
  ["com.apple.Safari"] = true,
  ["company.thebrowser.Browser"] = true,  -- Arc
}
-- A browser tab whose title contains one of these handles Ctrl+scroll itself (canvas zoom), so we step aside.
local PASSTHROUGH_TITLES = { "Figma" }
local POINTS_PER_STEP = 40   -- trackpad/pixel scroll distance per zoom step
local IDLE_RESET = 0.4       -- seconds without scrolling before a partial scroll is dropped
local TITLE_CACHE = 1.0      -- seconds a looked-up window title is reused (keeps Accessibility calls rare)

local P = hs.eventtap.event.properties
local acc = logic.newZoomAccumulator()
local lastScroll = 0
local titleAt, titleOf, titleApp = 0, nil, nil

local function unitsFrom(e)
  if e:getProperty(P.scrollWheelEventIsContinuous) == 1 then
    return e:getProperty(P.scrollWheelEventPointDeltaAxis1) / POINTS_PER_STEP
  end
  return e:getProperty(P.scrollWheelEventDeltaAxis1)
end

local function frontTitle(app)
  local now = hs.timer.secondsSinceEpoch()
  if titleApp ~= app:bundleID() or now - titleAt > TITLE_CACHE then
    local win = app:focusedWindow()
    titleOf, titleAt, titleApp = win and win:title() or nil, now, app:bundleID()
  end
  return titleOf
end

local function handle(e)
  if not logic.ctrlOnly(e:getFlags()) then return false end
  local app = hs.application.frontmostApplication()
  if not app or not ZOOM_APPS[app:bundleID()] then return false end
  if logic.titleMatches(frontTitle(app), PASSTHROUGH_TITLES) then return false end
  local units = unitsFrom(e)
  if units == 0 then return false end  -- sideways scroll: not ours
  local now = hs.timer.secondsSinceEpoch()
  if now - lastScroll > IDLE_RESET then acc.reset() end
  lastScroll = now
  local steps = acc.add(units)
  for _ = 1, math.abs(steps) do
    hs.eventtap.keyStroke({ "cmd" }, logic.keyFor(steps), 0)
  end
  return true  -- swallow, so the page does not also scroll
end

local tap = hs.eventtap.new({ hs.eventtap.event.types.scrollWheel }, handle)

function M.start() tap:start() end
function M.stop() tap:stop() end
function M.isRunning() return tap:isEnabled() end

return M
