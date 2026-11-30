-- TODO: status line (lualine.nvim)

local opt = vim.opt
vim.g.mapleader = " "

-- Pin Node for LSP servers. Mason's JS servers (tailwindcss, ts_ls, eslint, css)
-- run via `#!/usr/bin/env node`. Always use nvm's latest LTS (alias `lts/*`,
-- advanced by `nvm install --lts`), independent of the shell's default node, so
-- servers don't depend on .zshrc being sourced or on whatever per-project
-- `nvm use` (.nvmrc) the launching shell left on PATH (e.g. Node 16 breaks ts_ls).
-- Follow the alias chain (lts/* -> lts/lithium -> v26.13.1). A partial version
-- ("20") is matched against v20.x.y install dirs, newest wins.
do
	local nvm = vim.env.NVM_DIR or (vim.env.HOME .. "/.nvm")
	local alias = "lts/*"
	for _ = 1, 5 do
		local f = io.open(nvm .. "/alias/" .. alias)
		local target = f and f:read("*l")
		if f then f:close() end
		if not target or target == "" then break end
		alias = target
	end
	if alias == "lts/*" then
		-- No nvm at all (e.g. a Linux box with system node) is fine: stay silent.
		-- Only warn when nvm exists but has no LTS installed.
		if vim.uv.fs_stat(nvm) then
			vim.notify("nvm alias 'lts/*' not found in " .. nvm .. " (run `nvm install --lts`)", vim.log.levels.WARN)
		end
	else
		local prefix = "v" .. alias:gsub("^v", "")
		local best
		for _, dir in ipairs(vim.fn.glob(nvm .. "/versions/node/" .. prefix .. "*", false, true)) do
			local name = vim.fs.basename(dir)
			local ver = (name == prefix or vim.startswith(name, prefix .. ".")) and vim.version.parse(name)
			if ver and (not best or vim.version.gt(ver, best.ver)) then
				best = { ver = ver, dir = dir }
			end
		end
		if best then
			vim.env.PATH = best.dir .. "/bin:" .. vim.env.PATH
		else
			vim.notify("nvm node '" .. alias .. "' not installed in " .. nvm, vim.log.levels.WARN)
		end
	end
end

opt.mouse = "a"
opt.number = true
opt.cursorcolumn = true
opt.cursorline = true
opt.cursorlineopt = "both"
opt.scrolloff = 2
opt.termguicolors = true
opt.background = "dark"
opt.signcolumn = "yes"
opt.updatetime = 250

opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true

opt.wrap = true
opt.linebreak = true
opt.showbreak = "▶▶━┫"
opt.inccommand = "nosplit"

opt.grepprg = "rg --vimgrep --smart-case"
vim.cmd("cnoreabbrev rg silent grep")
vim.cmd("cnoreabbrev lrg silent lgrep")
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "grep",  command = "copen" })
vim.api.nvim_create_autocmd("QuickFixCmdPost", { pattern = "lgrep", command = "lopen" })

vim.keymap.set("n", "ZW", ":w<CR>")
vim.keymap.set("n", "<leader>x", ":bd<CR>")

opt.swapfile = false

-- Folds: enable folding but start fully expanded
opt.foldenable = true
opt.foldlevel = 99
opt.foldlevelstart = 99

-- Depth-aware `zm`: builtin zm decrements foldlevel from the current value, so
-- with foldlevelstart=99 the first ~96 presses do nothing visible. Instead,
-- treat a huge foldlevel as "fully open", measure the buffer's real max fold
-- depth, and fold one level at a time from there (foldlevel = maxdepth - 1
-- closes exactly the deepest folds).
vim.keymap.set("n", "zm", function()
	local lvl = vim.wo.foldlevel
	if lvl >= 20 then
		lvl = 0
		for l = 1, vim.fn.line("$") do
			lvl = math.max(lvl, vim.fn.foldlevel(l))
		end
	end
	vim.wo.foldlevel = math.max(lvl - 1, 0)
end, { desc = "Fold one level below buffer max fold depth" })

vim.api.nvim_create_autocmd({ "VimResized" }, {
	pattern = { "*" },
	command = "wincmd =",
})

-- gx: use Neovim 0.10+ built-in vim.ui.open() which calls xdg-open on Linux

-- Instantly save and load
opt.autoread = true
opt.autowriteall = true
vim.api.nvim_create_autocmd({ "FocusGained", "BufEnter" }, {
	pattern = { "*" },
	command = ":silent! !",
})
vim.api.nvim_create_autocmd({ "FocusLost", "BufLeave" }, {
	pattern = { "*" },
	command = ":silent! update",
})

-- Lazy.nvim bootstrap - see https://github.com/folke/lazy.nvim
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
	vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"https://github.com/folke/lazy.nvim.git",
		"--branch=stable", -- latest stable release
		lazypath,
	})
end
vim.opt.rtp:prepend(lazypath)

-- Recommended by nvim-tree - https://github.com/nvim-tree/nvim-tree.lua/blob/master/doc/nvim-tree-lua.txt / Quickstart setup
-- Disabling - :GBrowse
-- vim.g.loaded_netrw = 1
-- vim.g.loaded_netrwPlugin = 1

if not vim.g.lazy_did_setup then
	require("lazy").setup("plugins", {
		change_detection = { notify = false },
		-- No plugin here needs luarocks; skip lazy's hererocks bootstrap (otherwise
		-- :checkhealth lazy reports luarocks/lua5.1 as missing).
		rocks = { enabled = false },
		-- Keep the lockfile next to the real init.lua (this repo), not in
		-- ~/.config/nvim, so both machines share plugin pins via git.
		lockfile = vim.fs.dirname(vim.fn.resolve(vim.fn.stdpath("config") .. "/init.lua")) .. "/lazy-lock.json",
	})
end

-- Join/split lines using ^A as reversible separator
vim.keymap.set("n", "<leader>[j", ":%s/\\n/\x01/g<CR>:noh<CR>")
vim.keymap.set("v", "<leader>[j", ":s/\\n/\x01/g<CR>:noh<CR>")
vim.keymap.set("n", "<leader>]j", ":%s/\x01/\\r/g<CR>")
vim.keymap.set("v", "<leader>]j", ":s/\x01/\\r/g<CR>")
--[[
./lua/plugins.lua ]]
