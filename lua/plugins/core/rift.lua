-- rift.nvim: run language servers inside the project's Docker container.
return {
	"PrajwalChigod/rift.nvim",
	event = "VeryLazy",
	cmd = { "RiftInit", "RiftConnect", "RiftDisconnect", "RiftCleanup" },
	keys = {
		{
			"<leader>ri",
			function()
				vim.cmd("RiftInit")
			end,
			desc = "Bind project to container",
		},
		{
			"<leader>rc",
			function()
				vim.cmd("RiftConnect")
			end,
			desc = "Connect",
		},
		{
			"<leader>rd",
			function()
				vim.cmd("RiftDisconnect")
			end,
			desc = "Disconnect",
		},
		{
			"<leader>rD",
			function()
				vim.cmd("RiftCleanup")
			end,
			desc = "Clean up rift for this project",
		},
		{
			"<leader>rh",
			function()
				vim.cmd("checkhealth rift rift.lsp")
			end,
			desc = "Health check",
		},
		{
			"<leader>rl",
			function()
				vim.cmd.split(vim.fs.joinpath(vim.fn.stdpath("log"), "rift.log"))
			end,
			desc = "Open log",
		},
	},
	opts = {
		log_level = "info",
		auto_connect = true,
	},
	config = function(_, opts)
		require("rift").setup(opts)
	end,
}
