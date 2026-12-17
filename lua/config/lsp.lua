local function prepend_mason_bin_to_path()
	local mason_bin = vim.fs.joinpath(vim.fn.stdpath("data"), "mason", "bin")
	if vim.fn.isdirectory(mason_bin) == 0 then
		return
	end

	local path = vim.env.PATH or ""
	if string.find(path, mason_bin, 1, true) then
		return
	end

	local path_sep = vim.fn.has("win32") == 1 and ";" or ":"
	vim.env.PATH = path ~= "" and (mason_bin .. path_sep .. path) or mason_bin
end

prepend_mason_bin_to_path()

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("lsp-attach", { clear = true }),
	callback = function(event)
		local bufnr = event.buf
		local opts = { buf = bufnr, silent = true }

		vim.keymap.set("n", "grr", function()
			require("fzf-lua").lsp_references({ jump1 = false })
		end, vim.tbl_extend("force", opts, { desc = "LSP References (fzf)" }))

		vim.keymap.set("n", "gra", function()
			require("fzf-lua").lsp_code_actions()
		end, vim.tbl_extend("force", opts, { desc = "LSP Code Actions (fzf)" }))

		vim.keymap.set("n", "grn", vim.lsp.buf.rename, vim.tbl_extend("force", opts, { desc = "LSP Rename" }))

		vim.keymap.set("n", "gri", function()
			require("fzf-lua").lsp_implementations({ jump1 = false })
		end, vim.tbl_extend("force", opts, { desc = "LSP Implementations (fzf)" }))

		vim.keymap.set("n", "grt", function()
			require("fzf-lua").lsp_typedefs({ jump1 = false })
		end, vim.tbl_extend("force", opts, { desc = "LSP Type Definitions (fzf)" }))

		vim.keymap.set("n", "gd", function()
			require("fzf-lua").lsp_definitions()
		end, vim.tbl_extend("force", opts, { desc = "LSP Definitions (fzf)" }))

		vim.keymap.set("n", "gD", function()
			require("fzf-lua").lsp_declarations({ jump1 = false })
		end, vim.tbl_extend("force", opts, { desc = "LSP Declarations (fzf)" }))

		vim.keymap.set("n", "gO", function()
			require("fzf-lua").lsp_document_symbols()
		end, vim.tbl_extend("force", opts, { desc = "LSP Document Symbols (fzf)" }))

		vim.keymap.set("n", "gW", function()
			require("fzf-lua").lsp_workspace_symbols()
		end, vim.tbl_extend("force", opts, { desc = "LSP Workspace Symbols (fzf)" }))

		vim.keymap.set("n", "gh", vim.lsp.buf.hover, vim.tbl_extend("force", opts, { desc = "LSP Hover" }))
		vim.keymap.set(
			"n",
			"gs",
			vim.lsp.buf.signature_help,
			vim.tbl_extend("force", opts, { desc = "LSP Signature Help" })
		)

		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if client and client:supports_method("textDocument/inlayHint") then
			vim.keymap.set("n", "gi", function()
				vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = bufnr }), { bufnr = bufnr })
			end, vim.tbl_extend("force", opts, { desc = "LSP Toggle Inlay Hints" }))
		end

		-- Highlight other usages of the symbol under the cursor
		if client and client:supports_method("textDocument/documentHighlight") then
			local highlight_group = vim.api.nvim_create_augroup("lsp-document-highlight-" .. bufnr, { clear = true })

			vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
				group = highlight_group,
				buf = bufnr,
				callback = vim.lsp.buf.document_highlight,
			})

			vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
				group = highlight_group,
				buf = bufnr,
				callback = vim.lsp.buf.clear_references,
			})

			-- Clean up the buffer-local augroup when the client detaches
			vim.api.nvim_create_autocmd("LspDetach", {
				group = vim.api.nvim_create_augroup("lsp-document-highlight-detach-" .. bufnr, { clear = true }),
				buf = bufnr,
				callback = function(detach_event)
					if detach_event.data.client_id == event.data.client_id then
						pcall(vim.api.nvim_del_augroup_by_id, highlight_group)
					end
				end,
			})
		end
	end,
})

local servers = {
	lua_ls = {
		cmd = { "lua-language-server" },
		filetypes = { "lua" },
		root_markers = { { ".luarc.json", ".luarc.jsonc" }, ".git" },
		settings = {
			Lua = {
				runtime = { version = "LuaJIT" },
				diagnostics = { globals = { "vim" } },
				workspace = {
					-- Neovim's runtime (vim.*) plus lua_ls's bundled libuv types (vim.uv).
					-- nvim_get_runtime_file("", true) ran at startup and, with lazy-loaded
					-- plugins not yet on the rtp, only picked up lazy/catppuccin/treesitter.
					library = { vim.env.VIMRUNTIME, "${3rd}/luv/library" },
					checkThirdParty = false,
				},
				telemetry = { enable = false },
			},
		},
	},
	ty = {
		cmd = { "ty", "server" },
		filetypes = { "python" },
		root_markers = {
			"ty.toml",
			"pyproject.toml",
			"setup.py",
			"setup.cfg",
			"requirements.txt",
			"Pipfile",
			".git",
		},
		settings = {
			ty = {
				diagnosticMode = "workspace",
				showSyntaxErrors = true,
				completions = {
					autoImport = true,
					completeFunctionParentheses = true,
				},
				configuration = {
					rules = {
						["invalid-method-override"] = "warn",
						["not-iterable"] = "warn",
						["not-subscriptable"] = "warn",
						["possibly-missing-attribute"] = "warn",
						["possibly-missing-import"] = "warn",
						["possibly-unresolved-reference"] = "warn",
						["unresolved-import"] = "warn",
						["unresolved-reference"] = "warn",
					},
					src = {
						exclude = {
							"**/node_modules",
							"**/__pycache__",
							"**/.venv",
							"**/venv",
						},
					},
				},
			},
		},
		init_options = {
			logLevel = "error",
		},
	},
	ts_ls = {
		cmd = { "typescript-language-server", "--stdio" },
		filetypes = { "javascript", "typescript", "javascriptreact", "typescriptreact" },
		root_markers = { "tsconfig.json", "package.json", ".git" },
		-- ts_ls always checks with the project's own TypeScript, so there is no
		-- equivalent of vtsls's autoUseWorkspaceTsdk to set. The hints are the
		-- same ones vtsls had, under ts_ls's names.
		settings = {
			typescript = {
				inlayHints = {
					includeInlayParameterNameHints = "literals",
					includeInlayParameterNameHintsWhenArgumentMatchesName = false,
					includeInlayFunctionParameterTypeHints = true,
					includeInlayVariableTypeHints = false,
					includeInlayPropertyDeclarationTypeHints = true,
					includeInlayFunctionLikeReturnTypeHints = true,
					includeInlayEnumMemberValueHints = false,
				},
			},
			javascript = {
				inlayHints = {
					includeInlayParameterNameHints = "literals",
					includeInlayParameterNameHintsWhenArgumentMatchesName = false,
					includeInlayFunctionParameterTypeHints = true,
					includeInlayVariableTypeHints = false,
					includeInlayPropertyDeclarationTypeHints = true,
					includeInlayFunctionLikeReturnTypeHints = true,
					includeInlayEnumMemberValueHints = false,
				},
			},
		},
	},
	rust_analyzer = {
		cmd = { "rust-analyzer" },
		filetypes = { "rust" },
		root_markers = { "Cargo.toml", ".git" },
		settings = {
			["rust-analyzer"] = {
				cargo = {
					allFeatures = false,
					loadOutDirsFromCheck = false,
					runBuildScripts = false,
				},
				checkOnSave = {
					allFeatures = false,
					command = "clippy",
					extraArgs = { "--no-deps" },
				},
				procMacro = {
					enable = true,
					ignored = {
						["async-trait"] = { "async_trait" },
						["napi-derive"] = { "napi" },
						["async-recursion"] = { "async_recursion" },
					},
				},
			},
		},
	},
	clangd = {
		cmd = {
			"clangd",
			"--background-index",
			"--clang-tidy",
			"--header-insertion=iwyu",
			"--completion-style=detailed",
			"--function-arg-placeholders",
			"--fallback-style=llvm",
		},
		filetypes = { "c", "cpp", "objc", "objcpp", "cuda", "proto" },
		root_markers = {
			".clangd",
			".clang-tidy",
			".clang-format",
			"compile_commands.json",
			"compile_flags.txt",
			"configure.ac",
			".git",
		},
		init_options = {
			usePlaceholders = true,
			completeUnimported = true,
			clangdFileStatus = true,
		},
	},
	zls = {
		cmd = { "zls" },
		filetypes = { "zig" },
		root_markers = { "build.zig", ".git" },
	},
	gopls = {
		cmd = { "gopls" },
		filetypes = { "go", "gomod", "gowork", "gotmpl" },
		root_markers = { "go.work", "go.mod", ".git" },
		settings = {
			gopls = {
				analyses = {
					unusedparams = true,
				},
				staticcheck = true,
				gofumpt = true,
				hints = {
					assignVariableTypes = true,
					compositeLiteralFields = true,
					constantValues = true,
					parameterNames = true,
					rangeVariableTypes = true,
				},
			},
		},
	},
	bashls = {
		cmd = { "bash-language-server", "start" },
		filetypes = { "sh", "bash" },
		root_markers = { ".git" },
		settings = {
			bashIde = {
				globPattern = "**/*@(.sh|.inc|.bash|.command)",
				includeAllWorkspaceSymbols = true,
			},
		},
	},
	taplo = {
		cmd = { "taplo", "lsp", "stdio" },
		filetypes = { "toml" },
		root_markers = { ".git" },
		settings = {
			taplo = {
				configFile = {
					enabled = true,
				},
			},
		},
	},
}

-- Registering these forces `vim.lsp` (and its submodules) to load, so defer it
-- until a buffer actually needs a server instead of paying that cost on every
-- startup regardless of filetype.
local servers_registered = false
local function ensure_servers_registered()
	if servers_registered then
		return
	end
	servers_registered = true

	local capabilities = vim.lsp.protocol.make_client_capabilities()
	for name, config in pairs(servers) do
		config.capabilities = capabilities
		vim.lsp.config[name] = config
	end
end

local lsp_filetypes = {
	lua = { "lua_ls" },
	python = { "ty" },
	javascript = { "ts_ls" },
	typescript = { "ts_ls" },
	javascriptreact = { "ts_ls" },
	typescriptreact = { "ts_ls" },
	rust = { "rust_analyzer" },
	c = { "clangd" },
	cpp = { "clangd" },
	objc = { "clangd" },
	objcpp = { "clangd" },
	cuda = { "clangd" },
	proto = { "clangd" },
	zig = { "zls" },
	go = { "gopls" },
	gomod = { "gopls" },
	gowork = { "gopls" },
	gotmpl = { "gopls" },
	sh = { "bashls" },
	bash = { "bashls" },
	toml = { "taplo" },
}

vim.api.nvim_create_autocmd("FileType", {
	pattern = vim.tbl_keys(lsp_filetypes),
	callback = function(args)
		local servers_for_ft = lsp_filetypes[args.match]
		if not servers_for_ft then
			return
		end
		ensure_servers_registered()
		for _, server_name in ipairs(servers_for_ft) do
			vim.lsp.enable(server_name)
		end
	end,
})

vim.api.nvim_create_user_command("LspAttached", function()
  local clients = vim.lsp.get_clients({ bufnr = 0 })
  if #clients == 0 then
    print("No LSP attached")
    return
  end
  for _, c in ipairs(clients) do
    print(c.name)
  end
end, {})
