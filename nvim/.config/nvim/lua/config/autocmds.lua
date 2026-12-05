local api = vim.api
local autocmd = api.nvim_create_autocmd
local augroup = api.nvim_create_augroup

autocmd("TextYankPost", {
  group = augroup("highlight_yank", { clear = true }),
  callback = function()
    vim.hl.on_yank({ higroup = "Visual", timeout = 150, on_macro = false })
  end,
})

local cursorline = augroup("CursorLineControl", { clear = true })
autocmd("WinLeave", {
  group = cursorline,
  callback = function()
    vim.wo.cursorline = false
  end,
})

autocmd("WinEnter", {
  group = cursorline,
  callback = function()
    if api.nvim_win_get_config(0).relative == "" and vim.bo.buftype == "" then
      vim.wo.cursorline = true
    end
  end,
})

autocmd("OptionSet", {
  group = augroup("FzfThemeUpdate", { clear = true }),
  pattern = "background",
  callback = function()
    require("config.fzf_theme").update()
  end,
})

api.nvim_create_user_command("Fterm", function()
  require("config.fterm").toggle()
end, {})
