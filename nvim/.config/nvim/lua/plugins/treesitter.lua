local PARSERS = {
  "bash",
  "c",
  "cpp",
  "css",
  "dockerfile",
  "git_config",
  "git_rebase",
  "gitcommit",
  "go",
  "groovy",
  "html",
  "java",
  "javascript",
  "json",
  "lua",
  "markdown",
  "markdown_inline",
  "python",
  "query",
  "rust",
  "terraform",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
  "zsh",
}

local MAX_LINES = 50000
local MAX_BYTES = 2 * 1024 * 1024

local function too_large(buf)
  local lines = vim.api.nvim_buf_line_count(buf)
  return lines > MAX_LINES or vim.api.nvim_buf_get_offset(buf, lines) > MAX_BYTES
end

local PARSER_DIR = vim.fn.stdpath("data") .. "/site/parser"
local no_parser, no_parser_stamp = {}, nil

local function parser_dir_stamp()
  local st = vim.uv.fs_stat(PARSER_DIR)
  return st and (st.mtime.sec .. "." .. st.mtime.nsec) or ""
end

local function highlight(buf)
  if not vim.api.nvim_buf_is_loaded(buf) or vim.bo[buf].buftype ~= "" then
    return
  end
  if too_large(buf) then
    pcall(vim.treesitter.stop, buf)
    return
  end

  local ft = vim.bo[buf].filetype
  if no_parser[ft] then
    local stamp = parser_dir_stamp()
    if stamp == no_parser_stamp then
      return
    end
    no_parser, no_parser_stamp = {}, nil
  end
  if not pcall(vim.treesitter.start, buf) then
    no_parser_stamp = no_parser_stamp or parser_dir_stamp()
    no_parser[ft] = true
  end
end

return {
  "nvim-treesitter/nvim-treesitter",
  lazy = false,
  build = ":TSUpdate",
  config = function()
    vim.treesitter.language.register("tsx", "javascriptreact")

    vim.api.nvim_create_autocmd("FileType", {
      group = vim.api.nvim_create_augroup("TreesitterHighlight", { clear = true }),
      callback = function(args)
        highlight(args.buf)
      end,
    })

    vim.defer_fn(function()
      local ts = require("nvim-treesitter")
      local installed = {}
      for _, p in ipairs(ts.get_installed()) do
        installed[p] = true
      end
      local missing = vim.tbl_filter(function(p)
        return not installed[p]
      end, PARSERS)
      if #missing == 0 then
        return
      end
      ts.install(missing):await(function(err)
        vim.schedule(function()
          if err then
            vim.notify("Treesitter: some parsers failed to install", vim.log.levels.WARN)
          end
          for _, buf in ipairs(vim.api.nvim_list_bufs()) do
            highlight(buf)
          end
        end)
      end)
    end, 1000)
  end,
}
