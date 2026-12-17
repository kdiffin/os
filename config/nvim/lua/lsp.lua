-- Zero-plugin native Neovim 0.13 LSP configuration.

-- Crisp Void diagnostics
vim.diagnostic.config({
  severity_sort = true,
  underline = true,
  update_in_insert = false,
  virtual_text = {
    spacing = 2,
    source = "if_many",
    prefix = "·",
  },
  float = {
    border = "single",
    source = "if_many",
  },
  signs = {
    text = {
      [vim.diagnostic.severity.ERROR] = "E",
      [vim.diagnostic.severity.WARN] = "W",
      [vim.diagnostic.severity.INFO] = "I",
      [vim.diagnostic.severity.HINT] = "H",
    },
  },
})

-- Native completion popup options
vim.opt.completeopt = { "menu", "menuone", "noinsert", "popup" }

-- Server definitions (Neovim 0.13 vim.lsp.config)
local servers = {
  gopls = {
    cmd = { "gopls" },
    filetypes = { "go", "gomod", "gowork", "gotmpl" },
    root_markers = { "go.work", "go.mod", ".git" },
    settings = {
      gopls = {
        gofumpt = true,
        staticcheck = true,
        analyses = {
          unusedparams = true,
          nilness = true,
          unusedwrite = true,
        },
      },
    },
  },

  clangd = {
    cmd = { "clangd", "--background-index", "--clang-tidy" },
    filetypes = { "c", "cpp", "objc", "objcpp" },
    root_markers = { "compile_commands.json", ".clangd", ".git" },
  },

  basedpyright = {
    cmd = { "basedpyright-langserver", "--stdio" },
    filetypes = { "python" },
    root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "pyrightconfig.json", ".git" },
    settings = {
      basedpyright = {
        analysis = {
          autoSearchPaths = true,
          useLibraryCodeForTypes = true,
          diagnosticMode = "openFilesOnly",
        },
      },
    },
  },

  pyright = {
    cmd = { "pyright-langserver", "--stdio" },
    filetypes = { "python" },
    root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "pyrightconfig.json", ".git" },
    settings = {
      python = {
        analysis = {
          autoSearchPaths = true,
          useLibraryCodeForTypes = true,
          diagnosticMode = "openFilesOnly",
        },
      },
    },
  },

  pylsp = {
    cmd = { "pylsp" },
    filetypes = { "python" },
    root_markers = { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", ".git" },
  },

  yamlls = {
    cmd = { "yaml-language-server", "--stdio" },
    filetypes = { "yaml", "yaml.docker-compose" },
    root_markers = { ".git" },
    settings = {
      redhat = { telemetry = { enabled = false } },
      yaml = {
        validate = true,
        completion = true,
        hover = true,
        schemas = {
          kubernetes = {
            "*.k8s.yaml",
            "*.k8s.yml",
            "k8s/**/*.yaml",
            "k8s/**/*.yml",
            "manifests/**/*.yaml",
            "manifests/**/*.yml",
            "deploy/**/*.yaml",
            "deploy/**/*.yml",
            "deployment*.yaml",
            "service*.yaml",
            "ingress*.yaml",
            "configmap*.yaml",
            "kustomization.yaml",
          },
        },
      },
    },
  },

  marksman = {
    cmd = { "marksman", "server" },
    filetypes = { "markdown" },
    root_markers = { ".marksman.toml", ".git" },
  },

  markdown_oxide = {
    cmd = { "markdown-oxide" },
    filetypes = { "markdown" },
    root_markers = { ".moxide.toml", ".obsidian", ".git" },
  },

  bashls = {
    cmd = { "bash-language-server", "start" },
    filetypes = { "sh", "bash" },
    root_markers = { ".git" },
  },

  lua_ls = {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_markers = { ".luarc.json", ".luarc.jsonc", ".stylua.toml", ".git" },
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        diagnostics = { globals = { "vim" } },
        workspace = {
          checkThirdParty = false,
          library = { vim.env.VIMRUNTIME },
        },
        telemetry = { enable = false },
      },
    },
  },
}

-- Register all configs cleanly
for name, cfg in pairs(servers) do
  vim.lsp.config[name] = cfg
end

-- Enable only installed executables (and pick one per multi-option language)
local function enable_if_installed(name)
  local cmd = servers[name].cmd[1]
  if vim.fn.executable(cmd) == 1 then
    vim.lsp.enable(name)
    return true
  end
  return false
end

local function enable_first_installed(names)
  for _, name in ipairs(names) do
    if enable_if_installed(name) then
      return
    end
  end
end

enable_if_installed("gopls")
enable_if_installed("clangd")
enable_first_installed({ "basedpyright", "pyright", "pylsp" })
enable_if_installed("yamlls")
enable_first_installed({ "marksman", "markdown_oxide" })
enable_if_installed("bashls")
enable_if_installed("lua_ls")

-- Buffer-local LSP keymaps, native completion, and Go format-on-save
local lsp_group = vim.api.nvim_create_augroup("void_lsp", { clear = true })
local gofmt_group = vim.api.nvim_create_augroup("void_lsp_gofmt", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
  group = lsp_group,
  callback = function(args)
    local buf = args.buf
    local client = vim.lsp.get_client_by_id(args.data.client_id)

    local function bmap(mode, lhs, rhs, desc)
      vim.keymap.set(mode, lhs, rhs, { buffer = buf, desc = desc })
    end

    if client and client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, buf, { autotrigger = true })
      bmap("i", "<C-Space>", function()
        vim.lsp.completion.get()
      end, "Trigger LSP completion")
      bmap("i", "<C-@>", function()
        vim.lsp.completion.get()
      end, "Trigger LSP completion")
    end

    bmap("n", "gd", vim.lsp.buf.definition, "LSP definition")
    bmap("n", "gD", vim.lsp.buf.declaration, "LSP declaration")
    bmap("n", "gr", vim.lsp.buf.references, "LSP references")
    bmap("n", "gi", vim.lsp.buf.implementation, "LSP implementation")
    bmap("n", "K", function()
      vim.lsp.buf.hover({ border = "single" })
    end, "LSP hover")
    bmap({ "n", "v" }, "<leader>ca", vim.lsp.buf.code_action, "LSP code action")
    bmap("n", "<leader>cr", vim.lsp.buf.rename, "LSP rename")
    bmap("n", "<leader>cf", function()
      vim.lsp.buf.format({ async = true })
    end, "LSP format")
    bmap("n", "<leader>cd", function()
      vim.diagnostic.open_float({ border = "single" })
    end, "Line diagnostics")
    bmap("n", "[d", function()
      vim.diagnostic.jump({ count = -1, float = true })
    end, "Previous diagnostic")
    bmap("n", "]d", function()
      vim.diagnostic.jump({ count = 1, float = true })
    end, "Next diagnostic")

    -- Format Go buffers on save via gopls
    if client and client.name == "gopls" and client:supports_method("textDocument/formatting") then
      vim.api.nvim_clear_autocmds({ group = gofmt_group, buffer = buf })
      vim.api.nvim_create_autocmd("BufWritePre", {
        group = gofmt_group,
        buffer = buf,
        callback = function()
          vim.lsp.buf.format({ bufnr = buf, id = client.id, timeout_ms = 2000 })
        end,
      })
    end
  end,
})
