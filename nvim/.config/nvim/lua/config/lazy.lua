local fn = vim.fn
local uv = vim.uv

local lazypath = fn.stdpath("data") .. "/lazy/lazy.nvim"

if not uv.fs_stat(lazypath) then
  fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end

vim.o.rtp = lazypath .. "," .. vim.o.rtp

local options = {
  change_detection = { enabled = false },
  checker = { enabled = false },
  defaults = { lazy = true },
  rocks = { enabled = false },
  performance = {
    cache = { enabled = true },
    rtp = {
      disabled_plugins = {
        "gzip",
        "netrwPlugin",
        "rplugin",
        "tarPlugin",
        "tutor",
        "zipPlugin",
      },
    },
  },
}

require("lazy").setup("plugins", options)
