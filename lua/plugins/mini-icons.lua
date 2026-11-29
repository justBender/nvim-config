local directories = {
	".cache",
	".config",
	".git",
	".github",
	".local",
	".vim",
	"AppData",
	"Applications",
	"Desktop",
	"Documents",
	"Downloads",
	"Favorites",
	"Library",
	"Music",
	"Network",
	"Pictures",
	"ProgramData",
	"Projects",
	"Public",
	"System",
	"Templates",
	"Trash",
	"Volumes",
	"autoload",
	"bin",
	"boot",
	"build",
	"colors",
	"compiler",
	"dev",
	"doc",
	"docs",
	"etc",
	"ftdetect",
	"ftplugin",
	"home",
	"indent",
	"keymap",
	"lang",
	"lib",
	"lsp",
	"lua",
	"media",
	"mini.nvim",
	"mnt",
	"node_modules",
	"nvim",
	"opt",
	"pack",
	"parser",
	"plugin",
	"proc",
	"queries",
	"root",
	"rplugin",
	"sbin",
	"snippets",
	"spell",
	"src",
	"srv",
	"syntax",
	"test",
	"tests",
	"tmp",
	"tutor",
	"usr",
	"var",
}

return {
	{
		"nvim-mini/mini.icons",
		opts = function(_, opts)
			-- Fallback for directories without predefined icons
			opts.default = opts.default or {}
			opts.default.directory = {
				hl = "DirectoryIcon",
			}
			opts.default.file = {
				hl = "SnacksPickerFile",
			}
			opts.filetype = {
				hl = "SnacksPickerFile",
			}
			-- Override all predefined directory highlights
			opts.directory = opts.directory or {}
			opts.extension = {
				rs = { hl = "RustIcon" },
				lua = { hl = "LuaIcon" },
				js = { hl = "JsIcon" },
				html = { hl = "HtmlIcon" },
				css = { hl = "CssIcon" },
				xml = { hl = "XmlIcon" },
				yaml = { glyph = "", hl = "YamlIcon" },
				toml = { hl = "TomlIcon" },
				docker = { hl = "DockerIcon" },
				dockerignore = { hl = "DockerIcon" },
				svg = { hl = "SvgIcon" },
				json = { hl = "JsonIcon" },
				nginx = { hl = "NginxIcon" },
				git = { hl = "GitIcon" },
				png = { hl = "PngIcon" },
				jpg = { hl = "JpegIcon" },
				sh = { glyph = "󱆃", hl = "ShellIcon" },
				bash = { glyph = "", hl = "ShellIcon" },
				wasm = { glyph = "", hl = "WasmIcon" },
				scm = { hl = "ScmIcon" },
				gz = { hl = "SnacksPickerFile" },
			}
			opts.filetype = {
				["lua"] = { hl = "LuaIcon" },
				["rust"] = { hl = "RustIcon" },
				["javascript"] = { hl = "JsIcon" },
				["html"] = { hl = "HtmlIcon" },
				["css"] = { hl = "CssIcon" },
				["toml"] = { hl = "TomlIcon" },
				["dockerfile"] = { hl = "DockerIcon" },
				["dockerignore"] = { hl = "DockerIcon" },
				["xml"] = { hl = "XmlIcon" },
				["svg"] = { hl = "SvgIcon" },
				["json"] = { hl = "JsonIcon" },
				["env"] = { hl = "EnvIcon" },
			}
			opts.file = {
				["Dockerfile"] = { hl = "DockerIcon" },
				["Caddyfile"] = { glyph = "Ͼ", hl = "CaddyfileIcon" },
				[".dockerignore"] = { hl = "DockerIcon" },
				[".gitignore"] = { hl = "GitIcon" },
				["nginx.conf"] = { glyph = "", hl = "NginxConfIcon" },
				["config"] = { hl = "SnacksPickerFile" },
			}

			for _, name in ipairs(directories) do
				opts.directory[name] =
					vim.tbl_deep_extend("force", opts.directory[name] or {}, { hl = "DirectoryIcon" })
			end
		end,
	},
}
