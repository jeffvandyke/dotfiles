-- Hammerspoon entry point. Symlinked from ~/dotfiles/mac/hammerspoon by link-mac.sh.
require("hs.ipc")            -- enables the `hs` command-line tool
hs.accessibilityState(true)  -- prompts for Accessibility permission if missing

-- Globals on purpose: they keep the eventtaps and the timer from being garbage-collected.
scrollTabs = require("scrolltabs")  -- scroll over Chrome's tab strip switches tabs
scrollZoom = require("scrollzoom")  -- Ctrl+scroll zooms the page in browsers
scrollTabs.start()
scrollZoom.start()

-- macOS switches an eventtap off when Hammerspoon stalls for a moment (seen in practice: a slow
-- Accessibility call to Chrome was enough). Turn them back on instead of failing silently.
tapWatchdog = hs.timer.doEvery(5, function()
  for _, tap in ipairs({ scrollTabs, scrollZoom }) do
    if not tap.isRunning() then tap.start() end
  end
end)
