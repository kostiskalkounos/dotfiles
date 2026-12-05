return {
  { "JavaHello/spring-boot.nvim", opts = {} },
  { "hedyhli/outline.nvim", cmd = { "Outline", "OutlineOpen" }, opts = {} },
  { "j-hui/fidget.nvim", event = "LspAttach", opts = {} },
  { "lewis6991/gitsigns.nvim", event = "VeryLazy", opts = {} },
  { "mfussenegger/nvim-jdtls" },
  { "towolf/vim-helm", lazy = false },
  {
    "windwp/nvim-ts-autotag",
    ft = {
      "html",
      "xml",
      "javascript",
      "javascriptreact",
      "typescript",
      "typescriptreact",
      "vue",
      "svelte",
      "markdown",
    },
    opts = {},
  },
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
    "stevearc/conform.nvim",
    event = "BufWritePre",
    cmd = "ConformInfo",
    config = function()
      local biome = { "biome" }
      local g = vim.g
      require("conform").setup({
        formatters_by_ft = {
          go = { "goimports", "gofumpt" },
          lua = { "stylua" },
          python = { "ruff_organize_imports", "ruff_format" },
          css = biome,
          json = biome,
          jsonc = biome,
          javascript = biome,
          typescript = biome,
          typescriptreact = biome,
        },
        format_on_save = function()
          if g.disable_autoformat then
            return
          end
          return { timeout_ms = 500, lsp_format = "fallback", quiet = true }
        end,
      })
    end,
  },
  {
    "neovim/nvim-lspconfig",
    event = "VeryLazy",
    dependencies = {
      "mason-org/mason.nvim",
      "mason-org/mason-lspconfig.nvim",
      "saghen/blink.cmp",
    },
    config = function()
      require("config.handlers").setup()

      local servers = {
        "bashls",
        "biome",
        "clangd",
        "cssls",
        "dockerls",
        "gopls",
        "helm_ls",
        "html",
        "jdtls",
        "jsonls",
        "lemminx",
        "lua_ls",
        "rust_analyzer",
        "taplo",
        "terraformls",
        "ts_ls",
        "ty",
        "vimls",
        "yamlls",
      }

      local servers_settings = {
        bashls = { filetypes = { "bash", "sh", "zsh" } },
        lua_ls = {
          settings = {
            Lua = {
              diagnostics = {
                disable = { "missing-fields" },
                globals = { "hs", "jit", "require", "vim" },
              },
              telemetry = { enable = false },
              workspace = { checkThirdParty = false },
            },
          },
        },
      }

      require("mason").setup()

      local tools = {
        "delve",
        "gofumpt",
        "goimports",
        "java-debug-adapter",
        "java-test",
        "ruff",
        "stylua",
        "vscode-spring-boot-tools",
      }

      local lsp = vim.lsp
      lsp.log.set_level(vim.log.levels.OFF)

      for _, server_name in ipairs(servers) do
        if server_name ~= "jdtls" then
          if servers_settings[server_name] then
            lsp.config[server_name] = servers_settings[server_name]
          end
          lsp.enable(server_name)
        end
      end

      vim.defer_fn(function()
        require("mason-lspconfig").setup({
          automatic_enable = false,
          ensure_installed = servers,
        })

        local mason_registry = require("mason-registry")

        local missing_tools = vim.tbl_filter(function(tool)
          return not mason_registry.is_installed(tool)
        end, tools)

        if #missing_tools > 0 then
          vim.notify(
            "[mason-registry] installing " .. table.concat(missing_tools, ", "),
            vim.log.levels.INFO,
            { title = "Mason" }
          )
          mason_registry.refresh(function()
            for _, tool in ipairs(missing_tools) do
              local pkg = mason_registry.get_package(tool)
              pkg:once("install:success", function()
                vim.schedule(function()
                  vim.notify("[mason-registry] " .. tool .. " was installed", vim.log.levels.INFO, { title = "Mason" })
                end)
              end)
              pkg:once("install:failed", function()
                vim.schedule(function()
                  vim.notify(
                    "[mason-registry] " .. tool .. " failed to install",
                    vim.log.levels.ERROR,
                    { title = "Mason" }
                  )
                end)
              end)
              pkg:install()
            end
          end)
        end
      end, 1000)
    end,
  },
}
