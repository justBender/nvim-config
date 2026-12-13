return {
	{
		"folke/snacks.nvim",
		opts = {
			picker = {
				list = {
					enabled = true,
					hl = "SnacksPickerPathHidden",
				},
				---@class snacks.picker.icons
				icons = {
					files = {
						enabled = true, -- show file icons
						dir = "󰉋 ",
						dir_open = "󰝰 ",
						file = "󰈔 ",
					},
					keymaps = {
						nowait = "󰓅 ",
					},
					tree = {
						vertical = "│ ",
						middle = "├╴",
						last = "└╴",
					},
					undo = {
						saved = " ",
					},
					ui = {
						live = "󰐰",
						hidden = "h",
						ignored = "i",
						follow = "f",
						selected = "●",
						unselected = "○",
						-- selected = " ",
					},
					git = {
						enabled = true, -- show git icons
						commit = "󰜘", -- used by git log
						staged = "", -- staged changes. always overrides the type icons
						added = "",
						deleted = "",
						ignored = "",
						modified = "",
						renamed = "",
						unmerged = "",
						untracked = "?",
					},
					diagnostics = {
						Error = " ",
						Warn = " ",
						Hint = " ",
						Info = " ",
					},
					lsp = {
						unavailable = "",
						enabled = " ",
						disabled = " ",
						attached = "󰖩 ",
					},
					kinds = {
						Array = " ",
						Boolean = "󰨙 ",
						Class = " ",
						Color = " ",
						Control = " ",
						Collapsed = " ",
						Constant = "󰏿 ",
						Constructor = " ",
						Copilot = " ",
						Enum = " ",
						EnumMember = " ",
						Event = " ",
						Field = " ",
						File = " ",
						Folder = " ",
						Function = "󰊕 ",
						Interface = " ",
						Key = " ",
						Keyword = " ",
						Method = "󰊕 ",
						Module = " ",
						Namespace = "󰦮 ",
						Null = " ",
						Number = "󰎠 ",
						Object = " ",
						Operator = " ",
						Package = " ",
						Property = " ",
						Reference = " ",
						Snippet = "󱄽 ",
						String = " ",
						Struct = "󰆼 ",
						Text = " ",
						TypeParameter = " ",
						Unit = " ",
						Unknown = " ",
						Value = " ",
						Variable = "󰀫 ",
					},
				},
				-- only the git status icon is highlighted
				formatters = {
					file = {
						git_status_hl = false,
					},
				},
				sources = {
					explorer = {
						ignored = true,
						hidden = true,
					},
				},
			},
			-- to enable a fixed terminal height at startup
			-- and disable q to not close the terminal accidentally
			terminal = {
				win = {
					height = 8,
					keys = {
						q = false,
					},
				},
			},
			bigfile = { enabled = true },
			dashboard = { enabled = true },
			explorer = { enabled = true },
			image = {
				enabled = true,
				formats = {
					"png",
					"jpg",
					"jpeg",
					"gif",
					"bmp",
					"webp",
					"tiff",
					"heic",
					"avif",
					"mp4",
					"mov",
					"avi",
					"mkv",
					"webm",
					"pdf",
					"icns",
				},
				force = false, -- try displaying the image, even if the terminal does not support it
				doc = {
					-- enable image viewer for documents
					-- a treesitter parser must be available for the enabled languages.
					enabled = true,
					-- render the image inline in the buffer
					-- if your env doesn't support unicode placeholders, this will be disabled
					-- takes precedence over `opts.float` on supported terminals
					inline = true,
					-- render the image in a floating window
					-- only used if `opts.inline` is disabled
					float = true,
					max_width = 80,
					max_height = 40,
					-- Set to `true`, to conceal the image text when rendering inline.
					-- (experimental)
					---@param lang string tree-sitter language
					---@param type snacks.image.Type image type
					conceal = function(lang, type)
						-- only conceal math expressions
						return type == "math"
					end,
				},
				img_dirs = { "img", "images", "assets", "static", "public", "media", "attachments" },
				-- window options applied to windows displaying image buffers
				-- an image buffer is a buffer with `filetype=image`
				wo = {
					wrap = false,
					number = false,
					relativenumber = false,
					cursorcolumn = false,
					signcolumn = "no",
					foldcolumn = "0",
					list = false,
					spell = false,
					statuscolumn = "",
				},
				cache = vim.fn.stdpath("cache") .. "/snacks/image",
				debug = {
					request = false,
					convert = false,
					placement = false,
				},
				env = {},
				-- icons used to show where an inline image is located that is
				-- rendered below the text.
				icons = {
					math = "󰪚 ",
					chart = "󰄧 ",
					image = " ",
				},
			},
			indent = { enabled = true },
			input = { enabled = true },
			notifier = { enabled = true },
			quickfile = { enabled = true },
			scope = { enabled = true },
			scroll = { enabled = true },
			statuscolumn = { enabled = true },
			words = { enabled = true },
		},
	},
}
