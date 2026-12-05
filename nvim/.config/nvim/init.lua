if not vim.env.XDG_RUNTIME_DIR then
  vim.env.XDG_RUNTIME_DIR = vim.fn.fnamemodify(vim.fn.stdpath("run"), ":h")
end

if vim.loader then
  vim.loader.enable()
end

require("vim._core.ui2").enable({})

_G.stdpaths = {
  data = vim.fn.stdpath("data"),
  cache = vim.fn.stdpath("cache"),
}

require("config")
