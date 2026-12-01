---@type LazySpec
return {
	----------------------------------------------------------------------------
	-- Shared dependency
	----------------------------------------------------------------------------
	"nvim-lua/plenary.nvim",

	----------------------------------------------------------------------------
	-- Basics, file-local
	----------------------------------------------------------------------------
	"tpope/vim-unimpaired",
	"tpope/vim-abolish",
	-- vim-commentary removed: Neovim 0.10+ has built-in gc/gcc commenting
	{
		"kylechui/nvim-surround",
		version = "*",
		event = "VeryLazy",
		config = true,
	},

	-- Prevents heavy plugins (treesitter, LSP etc.) from loading on large files
	"LunarVim/bigfile.nvim",

	-- Allows reading markdown files easier - useful when reading AI's main
	-- consumable output
	{
		"brianhuster/live-preview.nvim",
		-- Load on :LivePreview too, not only on the <C-p> key below.
		cmd = "LivePreview",
		dependencies = {
			-- You can choose one of the following pickers
			"nvim-telescope/telescope.nvim",
		},
		keys = {
			{ "<C-p>", "<cmd>LivePreview start<cr>", desc = "Open live preview for MD/HTML/SVG/AsciiDoc" },
		},
	},

	-- Reads aloud from the cursor, or the visual selection, with a local voice. The <leader>m keys
	-- work like a media player's buttons. :checkhealth simple-file-tts checks the setup.
	-- To work on it from ~/projects/simple-file-tts instead, add `dev = true` (don't push that).
	{
		"jeffvandyke/simple-file-tts",
		lazy = false, -- it loads itself on first use; this keeps :TTS and :checkhealth available
		build = "uv sync --frozen",
		opts = {},
		keys = {
			{ "<leader>mm", "<cmd>TTS<cr>", mode = { "n", "x" }, desc = "Read aloud" },
			{ "<leader>mp", "<cmd>TTS pause<cr>", desc = "Pause/resume reading" },
			{ "<leader>ms", "<cmd>TTS stop<cr>", desc = "Stop reading" },
			{ "<leader>mn", "<cmd>TTS next<cr>", desc = "Read the next part" },
			{ "<leader>mN", "<cmd>TTS prev<cr>", desc = "Read the previous part" },
		},
	},

	----------------------------------------------------------------------------
	-- Miscellanous
	----------------------------------------------------------------------------
	{
		"folke/tokyonight.nvim",
		lazy = false, -- make sure we load this during startup if it is your main colorscheme
		priority = 1000, -- make sure to load this before all the other start plugins
		config = function()
			vim.cmd([[colorscheme tokyonight]])
		end,
	},
	{
		"alexghergh/nvim-tmux-navigation",
		opts = {
			disable_when_zoomed = true,
			keybindings = {
				left = "<A-h>",
				down = "<A-j>",
				up = "<A-k>",
				right = "<A-l>",
			},
		},
	},
	{
		"catgoose/nvim-colorizer.lua",
		opts = {
			"*", -- Highlight color within all files
		},
	},
	{
		"folke/which-key.nvim",
		keys = { "<leader>", "<c-r>", "<c-w>", '"', "'", "`", "c", "v", "g" },
		cmd = "WhichKey",
		config = true,
	},

	----------------------------------------------------------------------------
	-- Git integration
	----------------------------------------------------------------------------
	"tpope/vim-fugitive",
	"tpope/vim-rhubarb",
	{
		"lewis6991/gitsigns.nvim",
		event = "BufRead",
		opts = {
			on_attach = function(bufnr)
				local gs = package.loaded.gitsigns

				local function map(mode, l, r, opts)
					opts = opts or {}
					opts.buffer = bufnr
					vim.keymap.set(mode, l, r, opts)
				end

				-- Navigation
				map("n", "]c", function()
					if vim.wo.diff then
						return "]c"
					end
					vim.schedule(function()
						gs.next_hunk()
					end)
					return "<Ignore>"
				end, { expr = true })

				map("n", "[c", function()
					if vim.wo.diff then
						return "[c"
					end
					vim.schedule(function()
						gs.prev_hunk()
					end)
					return "<Ignore>"
				end, { expr = true })

				-- Actions
				map("n", "<leader>hs", gs.stage_hunk, { desc = "GS Stage hunk" })
				map("n", "<leader>hr", gs.reset_hunk, { desc = "GS Reset hunk" })
				map("v", "<leader>hs", function()
					gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
				end, { desc = "GS Stage Hunk (v)" })
				map("v", "<leader>hr", function()
					gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
				end, { desc = "GS Reset Hunk (v)" })
				map("n", "<leader>hS", gs.stage_buffer, { desc = "GS Stage buffer" })
				map("n", "<leader>hu", gs.undo_stage_hunk, { desc = "GS Undo stage hunk" })
				map("n", "<leader>hR", gs.reset_buffer, { desc = "GS Reset buffer" })
				map("n", "<leader>hp", gs.preview_hunk, { desc = "GS Preview hunk" })
				map("n", "<leader>hb", function()
					gs.blame_line({ full = true })
				end, { desc = "GS blame line" })
				map("n", "<leader>tb", gs.toggle_current_line_blame, { desc = "GS Toggle current line blame" })
				map("n", "<leader>hd", gs.diffthis, { desc = "GS Diffthis" })
				map("n", "<leader>hD", function()
					gs.diffthis("~")
				end, { desc = "GS Diffthis ~" })
				map("n", "<leader>td", gs.toggle_deleted, { desc = "GS Toggle Deleted" })

				-- Text object
				map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>")
			end,
		},
	},

	----------------------------------------------------------------------------
	-- Explorer / folder navigation
	----------------------------------------------------------------------------
	{
		"nvim-tree/nvim-tree.lua",
		opts = {
			update_focused_file = {
				enable = true,
			},
			view = {
				width = 40,
			},
		},
		keys = {
			{ "<Leader>e", "<cmd> NvimTreeFindFile! <CR>", { desc = "Nvim tree find file" } },
		},
	},
	"nvim-tree/nvim-web-devicons",

	----------------------------------------------------------------------------
	-- Treesitter (main branch: parser management only; highlight/folds/indent
	-- are built into Neovim 0.12 and enabled by the FileType autocmd below)
	-- NOTE: does not support lazy-loading (README requirement).
	----------------------------------------------------------------------------
	{
		"nvim-treesitter/nvim-treesitter",
		branch = "main",
		lazy = false,
		build = ":TSUpdate",
		init = function()
			local parsers = {
				-- Languages matching active LSP servers
				"lua", "rust", "ruby", "javascript", "typescript",
				"tsx", "css", "html", "python", "terraform", "hcl", "php",
				-- Web / config formats
				"json", "yaml", "toml", "markdown", "markdown_inline",
				"graphql", "svelte",
				-- Shell / tooling
				"bash", "dockerfile", "regex",
				-- Neovim / editor
				"vim", "vimdoc", "query",
				-- Git
				"gitignore", "gitcommit", "git_rebase",
				-- C (required by several parsers internally)
				"c",
				-- Embedded / hardware development
				"cpp", "asm", "cmake", "make",
				"devicetree",  -- .dts/.dtsi kernel device trees
				"vhdl",        -- HDL (VHDL)
				"tcl",         -- Xilinx/Vivado tooling
			}
			-- Runs asynchronously and is a no-op for already-installed parsers.
			require("nvim-treesitter").install(parsers)

			-- Enable treesitter features for every filetype that maps to one of the
			-- parsers above. Derived from the list (not hand-written) because parser
			-- names differ from Neovim filetypes: tsx -> typescriptreact, bash -> sh,
			-- devicetree -> dts, git_rebase -> gitrebase, ...
			local filetypes = {}
			for _, lang in ipairs(parsers) do
				vim.list_extend(filetypes, vim.treesitter.language.get_filetypes(lang))
			end
			vim.api.nvim_create_autocmd("FileType", {
				pattern = filetypes,
				callback = function(ev)
					-- highlights; pcall: parser may not be installed yet on first run
					if not pcall(vim.treesitter.start, ev.buf) then
						return
					end
					-- folds
					vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
					vim.wo[0][0].foldmethod = "expr"
					-- indent (experimental)
					vim.bo[ev.buf].indentexpr = "v:lua.require'nvim-treesitter'.indentexpr()"
				end,
			})
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-textobjects",
		branch = "main",
		config = function()
			require("nvim-treesitter-textobjects").setup({})
			-- Select
			local ts_select = require("nvim-treesitter-textobjects.select")
			for lhs, query in pairs({
				af = { "@function.outer", "Select outer function" },
				["if"] = { "@function.inner", "Select inner function" },
				ac = { "@class.outer", "Select outer class" },
				ic = { "@class.inner", "Select inner part of a class region" },
			}) do
				vim.keymap.set({ "x", "o" }, lhs, function()
					ts_select.select_textobject(query[1], "textobjects")
				end, { desc = query[2] })
			end
		end,
	},
	{
		"nvim-treesitter/nvim-treesitter-context",
		opts = {
			enable = true,
			mode = "cursor",
			trim_scope = "outer",
			separator = "-",
		},
	},
	{
		"stevearc/aerial.nvim",
		config = function()
			require("aerial").setup({})
			vim.keymap.set("n", "<leader>o", "<cmd>AerialOpen<CR>")
		end,
	},

	----------------------------------------------------------------------------
	-- Multi-file navigation | Telescope
	----------------------------------------------------------------------------
	{
		"nvim-telescope/telescope.nvim",
		-- Latest release (v0.2.x). The old 0.1.x branch is frozen (May 2024) and its
		-- previewer calls the treesitter-master API (ft_to_lang), which errors on
		-- nvim-treesitter main.
		version = "*",
		cmd = "Telescope",
		dependencies = {
			{
				"nvim-telescope/telescope-fzf-native.nvim",
				build = "make",
			},
			"nvim-telescope/telescope-symbols.nvim",
		},
		config = function(_, opts)
			require("telescope").setup(opts)
			require("telescope").load_extension("fzf")
			require("telescope").load_extension("aerial")
		end,
		opts = {
			pickers = {
				colorscheme = {
					enable_preview = true,
				},
			},
		},
		keys = {
			{ "<leader>ts", "<cmd>Telescope<cr>", desc = "Open Telescope" },
			{ "<leader>fd", "<cmd>Telescope diagnostics<cr>", desc = "Open diagnostics" },
			{ "<leader>fe", "<cmd>Telescope symbols<cr>", desc = "Find symbols/emojis" },
			{ "<leader>fs", "<cmd>Telescope vim_options<cr>", desc = "Telescope vim_options" },
			{ "<leader>ff", "<cmd>Telescope find_files<cr>", desc = "Find files" },
			{ "<leader>fa", "<cmd>Telescope find_files no_ignore=true hidden=true<cr>", desc = "Find all files" },
			{ "<leader>fo", "<cmd>Telescope oldfiles<cr>", desc = "Find oldfiles" },
			{ "<leader>fk", "<cmd>Telescope keymaps<cr>", desc = "View keymaps" },
			{ "<leader>fw", "<cmd>Telescope live_grep<cr>", desc = "Live grep" },
			{ "<leader>fb", "<cmd>Telescope current_buffer_fuzzy_find<cr>", desc = "Find in current buffer" },
			{ "<leader>fh", "<cmd>Telescope help_tags<cr>", desc = "find help tags" },
			{ "<leader>ft", "<cmd>Telescope aerial<cr>", desc = "find aerial symbols/tags" },
			{ "<leader>gf", "<cmd>Telescope git_files<cr>", desc = "Telescope Git Files" },
			{ "<leader>gh", "<cmd>Telescope git_stash<cr>", desc = "Telescope Git Stash" },
			{ "<leader>gs", "<cmd>Telescope git_status<cr>", desc = "Telescope Git Status" },
			{ "<leader>gc", "<cmd>Telescope git_commits<cr>", desc = "Telescope Git Commits" },
			{ "<leader>gl", "<cmd>Telescope git_bcommits<cr>", desc = "Telescope Git Buffer Commits (log)" },
			{ "<leader>gb", "<cmd>Telescope git_branches<cr>", desc = "Telescope Git Branches" },
		},
	},

	----------------------------------------------------------------------------
	-- LSP - Language Server Protocol
	----------------------------------------------------------------------------
	{
		"neovim/nvim-lspconfig",
		dependencies = {
			{
				"folke/lazydev.nvim",
				ft = "lua",
				opts = {
					library = {
						{ path = "${3rd}/luv/library", words = { "vim%.uv" } },
					},
				},
			},
			{
				"folke/neoconf.nvim",
				opts = {},
			},
			{
				"mason-org/mason.nvim", -- moved from williamboman/
			},
			{
				"mason-org/mason-lspconfig.nvim",
			},
		},
		config = function()
			-- Only log LSP errors. The default (WARN) let tailwindcss alone write
			-- ~1M lines (300+ MB) of per-file "requires a preprocessor" warnings.
			vim.lsp.log.set_level(vim.log.levels.ERROR)

			require("mason").setup({})
			-- Note: mason.setup() doesn't support ensure_installed for formatters/linters.
			-- Install manually once with :MasonInstall black prettier stylua isort
			require("mason-lspconfig").setup({
				-- v2 defaults to automatic_enable = true, which starts EVERY installed
				-- Mason server (e.g. a leftover pylsp next to pyright). The explicit
				-- vim.lsp.enable() list below is the single source of truth.
				automatic_enable = false,
				ensure_installed = {
					"lua_ls",
					"rust_analyzer",
					"ruby_lsp",
					"rubocop",
					"sorbet",
					"ts_ls",
					"eslint",
					"tailwindcss",
					"cssls",
					"pyright",
					"ruff",
					"terraformls",
					-- "phpactor",
				},
			})

			-- Neovim 0.11 native LSP API (replaces require('lspconfig').server.setup())
			-- nvim-lspconfig provides server configs via runtimepath; vim.lsp.enable() activates them.

			-- Per-server settings overrides
			vim.lsp.config("lua_ls", {
				settings = {
					Lua = {
						completion = {
							callSnippet = "Replace",
						},
					},
				},
			})

			-- terraform-ls streams verbose logs to stderr, and Neovim records server
			-- stderr as ERROR in lsp.log (~10k lines in a few seconds). Send its own
			-- logs away; re-point -log-file at a real path when debugging it.
			vim.lsp.config("terraformls", {
				cmd = { "terraform-ls", "serve", "-log-file", "/dev/null" },
			})

			-- sorbet only works inside a Sorbet project (needs sorbet/config); without
			-- this it starts for every Ruby file and dies with "requires a single
			-- input directory". workspace_required = don't start without a root.
			vim.lsp.config("sorbet", {
				root_markers = { "sorbet/config" },
				workspace_required = true,
			})

			-- pyright: type-checking, completion, go-to-def. npm-based install
			-- (like ts_ls/eslint below), not a mason-managed Python venv, so it's
			-- unaffected by system Python upgrades (unlike the old pylsp, whose
			-- venv broke when Manjaro bumped 3.13 -> 3.14).
			--
			-- root_dir already resolves to the nearest ancestor with a
			-- pyproject.toml/setup.py/etc (see root_markers in nvim-lspconfig's
			-- pyright.lua), which for a repo like trainer/pyproject.toml means
			-- root_dir is trainer/, not the outer git root. But pyright doesn't
			-- auto-discover an arbitrary venv there on its own (that's normally
			-- done by VS Code's Python extension) — so point it at whichever
			-- common venv dir exists under that root, regardless of how it was
			-- created (uv, poetry --in-project, plain venv, ...).
			vim.lsp.config("pyright", {
				before_init = function(_, config)
					local root = config.root_dir
					if not root then
						return
					end
					for _, name in ipairs({ ".venv", "venv", ".env" }) do
						local python = root .. "/" .. name .. "/bin/python"
						if vim.uv.fs_stat(python) then
							-- Mutate config.settings in place (don't reassign the table):
							-- client.settings (what answers workspace/configuration) is
							-- captured as this same table reference at client-construction
							-- time, before before_init runs. Reassigning config.settings to
							-- a new table here would silently orphan that reference.
							config.settings = config.settings or {}
							config.settings.python = vim.tbl_deep_extend("force", config.settings.python or {}, {
								pythonPath = python,
							})
							break
						end
					end
				end,
			})

			-- ruff: linting only; defer hover to pyright to avoid duplicate/
			-- conflicting hover popups.
			vim.lsp.config("ruff", {
				on_attach = function(client)
					client.server_capabilities.hoverProvider = false
				end,
			})

			-- Enable all servers (default configs supplied by nvim-lspconfig)
			vim.lsp.enable({
				"lua_ls", "rust_analyzer", "ruby_lsp", "rubocop", "sorbet",
				"ts_ls", "eslint", "tailwindcss", "cssls", "pyright", "ruff",
				"terraformls",
			})

			-- Global diagnostic mappings
			vim.keymap.set("n", "<space>d", vim.diagnostic.open_float, { desc = "LSP diagnostic open float" })
			-- goto_prev/goto_next are deprecated (0.11); jump() is the replacement
			vim.keymap.set("n", "[d", function()
				vim.diagnostic.jump({ count = -1, float = true })
			end, { desc = "LSP Goto prev diagnostic" })
			vim.keymap.set("n", "]d", function()
				vim.diagnostic.jump({ count = 1, float = true })
			end, { desc = "LSP Goto next diagnostic" })
			vim.keymap.set("n", "<space>lq", vim.diagnostic.setloclist, { desc = "LSP diagnostic to location list" })

			-- Use LspAttach autocommand to only map the following keys
			-- after the language server attaches to the current buffer
			vim.api.nvim_create_autocmd("LspAttach", {
				group = vim.api.nvim_create_augroup("UserLspConfig", {}),
				callback = function(ev)
					vim.keymap.set("n", "gd", vim.lsp.buf.definition, { buffer = ev.buf, desc = "LSP Definition" })
					vim.keymap.set("n", "K", vim.lsp.buf.hover, { buffer = ev.buf, desc = "LSP Hover" })
					vim.keymap.set("n", "gr", function()
						require("telescope.builtin").lsp_references({ show_line = false })
					end, { buffer = ev.buf, desc = "LSP References" })
					vim.keymap.set("n", "<leader>lt", vim.lsp.buf.type_definition, { buffer = ev.buf, desc = "LSP Type Definition" })
					vim.keymap.set("n", "<leader>lD", vim.lsp.buf.declaration, { buffer = ev.buf, desc = "LSP Declaration" })
					vim.keymap.set("n", "<leader>li", vim.lsp.buf.implementation, { buffer = ev.buf, desc = "LSP Implementation" })
					vim.keymap.set("n", "<C-k>", vim.lsp.buf.signature_help, { buffer = ev.buf, desc = "LSP Signature Help" })
					vim.keymap.set("n", "<leader>wa", vim.lsp.buf.add_workspace_folder, { buffer = ev.buf, desc = "LSP Add Workspace Folder" })
					vim.keymap.set("n", "<leader>wr", vim.lsp.buf.remove_workspace_folder, { buffer = ev.buf, desc = "LSP Remove Workspace Folder" })
					vim.keymap.set("n", "<leader>wl", function()
						print(vim.inspect(vim.lsp.buf.list_workspace_folders()))
					end, { buffer = ev.buf, desc = "LSP List Workspace Folders" })
					vim.keymap.set("n", "<leader>rn", vim.lsp.buf.rename, { buffer = ev.buf, desc = "LSP Rename" })
					vim.keymap.set({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, { buffer = ev.buf, desc = "LSP Code Action" })
					-- NOTE - using conform.nvim for formatting, with LSP fallback

					-- Enable inlay hints (Neovim 0.10+) — e.g. inferred types in Rust
					if vim.lsp.inlay_hint then
						vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
					end
				end,
			})
		end,
	},

	----------------------------------------------------------------------------
	-- Formatting
	----------------------------------------------------------------------------
	{
		"stevearc/conform.nvim",
		event = { "BufReadPre", "BufNewFile" },
		config = function()
			local conform = require("conform")

			conform.setup({
				formatters_by_ft = {
					javascript = { "prettier" },
					typescript = { "prettier" },
					javascriptreact = { "prettier" },
					typescriptreact = { "prettier" },
					svelte = { "prettier" },
					css = { "prettier" },
					html = { "prettier" },
					json = { "prettier" },
					jsonc = { "prettier" },
					yaml = { "prettier" },
					markdown = { "prettier" },
					graphql = { "prettier" },
					lua = { "stylua" },
					python = { "isort", "black" },
				},
			})
			vim.keymap.set({ "n", "v" }, "<Leader>lf", function()
				conform.format({
					lsp_format = "fallback",
					async = false,
				})
			end, { desc = "Format file" })
		end,
	},

	----------------------------------------------------------------------------
	-- CMP - autocomplete
	----------------------------------------------------------------------------
	{
		"L3MON4D3/LuaSnip",
	},
	{
		"hrsh7th/nvim-cmp",
		event = "InsertEnter",
		dependencies = {
			"hrsh7th/cmp-nvim-lsp",
			"hrsh7th/cmp-nvim-lua",
			"hrsh7th/cmp-buffer",
			"hrsh7th/cmp-path",
			"saadparwaiz1/cmp_luasnip",
		},
		config = function()
			local cmp = require("cmp")
			cmp.setup({
				mapping = cmp.mapping.preset.insert({
					["<C-b>"] = cmp.mapping.scroll_docs(-4),
					["<C-f>"] = cmp.mapping.scroll_docs(4),
					["<C-Space>"] = cmp.mapping.complete(),
					["<C-e>"] = cmp.mapping.abort(),
					["<CR>"] = cmp.mapping.confirm({ select = false }),
				}),
				snippet = {
					expand = function(args)
						require("luasnip").lsp_expand(args.body)
					end,
				},
				sources = {
					{ name = "lazydev", group_index = 0 },
					{ name = "luasnip" },
					{ name = "nvim_lsp" },
					{ name = "buffer" },
					{ name = "nvim_lua" },
					{ name = "path" },
				},
			})
		end,
	},
}
