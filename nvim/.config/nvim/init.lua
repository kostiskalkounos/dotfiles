if not vim.env.XDG_RUNTIME_DIR then
  vim.env.XDG_RUNTIME_DIR = vim.fn.fnamemodify(vim.fn.stdpath("run"), ":h")
end

vim.loader.enable()

require("vim._core.ui2").enable({})
require("config")
