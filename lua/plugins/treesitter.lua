return {
	{
		"nvim-treesitter/nvim-treesitter",
		lazy = false,
		config = require("nvim-treesitter").setup({
			highlight = { enable = true },
			indent = { enable = true },
		}),
		branch = "main",
		commit = vim.fn.has("nvim-0.12") == 0 and "7caec274fd19c12b55902a5b795100d21531391f" or nil,
		version = false, -- last release is way too old and doesn't work on Windows
		build = function()
			local TS = require("nvim-treesitter")
			if not TS.get_installed then
				LazyVim.error("Please restart Neovim and run `:TSUpdate` to use the `nvim-treesitter` **main** branch.")
				return
			end
			-- make sure we're using the latest treesitter util
			package.loaded["lazyvim.util.treesitter"] = nil
			LazyVim.treesitter.build(function()
				TS.update(nil, { summary = true })
			end)
		end,
		event = { "LazyFile", "VeryLazy" },
		cmd = { "TSUpdate", "TSInstall", "TSLog", "TSUninstall" },
		opts_extend = { "ensure_installed" },
		-- @alias lazyvim.TSFeat { enable?: boolean, disable?: string[] }
		-- @class lazyvim.TSConfig: TSConfig
		opts = {
			ensure_installed = {
				"awk",
				"bash",
				"caddy",
				"c",
				"css",
				"diff",
				"dockerfile",
				"groovy",
				"html",
				"java",
				"javascript",
				"json",
				"json5",
				"jsx",
				"lua",
				"luap",
				"luadoc",
				"markdown",
				"markdown_inline",
				"nginx",
				"pem",
				"printf",
				"python",
				"query",
				"regex",
				"rust",
				"scheme",
				"scss",
				"sql",
				"toml",
				"tsx",
				"typescript",
				"vim",
				"vimdoc",
				"vue",
				"xml",
				"yaml",
			},
		},
	},
}
