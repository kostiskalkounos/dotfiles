return {
  "saghen/blink.cmp",
  event = "VeryLazy",
  dependencies = "rafamadriz/friendly-snippets",
  version = "*",
  opts = {
    keymap = {
      ["<C-Space>"] = { "show" },
      ["<C-b>"] = { "scroll_documentation_up", "fallback" },
      ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
      ["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
      ["<cr>"] = { "accept", "fallback" },
    },
    completion = {
      list = {
        selection = { preselect = true, auto_insert = false },
        max_items = 10,
      },
      menu = { auto_show = true },
      documentation = { auto_show = true },
    },
    cmdline = { enabled = false },
    sources = {
      default = function()
        local active = vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()]
        local ok, node = false, nil
        if active then
          ok, node = pcall(vim.treesitter.get_node)
        end
        if not ok or not node then
          return { "lsp", "buffer", "path", "snippets" }
        end
        local type = node:type()
        local sources = { "lsp", "buffer" }
        if not type:find("comment", 1, true) then
          sources[#sources + 1] = "path"
        end
        if not type:find("string", 1, true) then
          sources[#sources + 1] = "snippets"
        end
        return sources
      end,
      per_filetype = {
        lua = { inherit_defaults = true, "lazydev" },
      },
      providers = {
        lazydev = {
          name = "LazyDev",
          module = "lazydev.integrations.blink",
          score_offset = 100,
        },
      },
    },
    appearance = {
      kind_icons = {
        Class = " ",
        Color = " ",
        Constant = " ",
        Constructor = " ",
        Enum = " ",
        EnumMember = " ",
        Event = " ",
        Field = " ",
        File = " ",
        Folder = " ",
        Function = " ",
        Interface = " ",
        Keyword = " ",
        Method = " ",
        Module = " ",
        Operator = " ",
        Property = " ",
        Reference = " ",
        Snippet = " ",
        Struct = " ",
        Text = " ",
        TypeParameter = " ",
        Unit = " ",
        Value = " ",
        Variable = " ",
      },
    },
  },
}
