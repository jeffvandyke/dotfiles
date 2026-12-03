-- Hammerspoon entry point. Symlinked from ~/dotfiles/mac/hammerspoon by link-mac.sh.
require("hs.ipc")            -- enables the `hs` command-line tool
hs.accessibilityState(true)  -- prompts for Accessibility permission if missing

scrollTabs = require("scrolltabs")  -- global on purpose: keeps the eventtap from being garbage-collected
scrollTabs.start()
