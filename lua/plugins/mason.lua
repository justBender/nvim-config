return {
	{
		"mason-org/mason.nvim",
		opts = {
			firewall = {
				enabled = false,
				auto_managed = false,
			},
			ui = {
				-- Whether to automatically check for new versions when opening the :Mason window.
				check_outdated_packages_on_open = true,
				icons = {
					package_installed = "✓",
					package_pending = "➜",
					package_uninstalled = "✗",
				},
			},
		},
	},
}
