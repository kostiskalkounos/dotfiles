local M = {}

local api = vim.api
local state = { buf = -1, win = -1 }

function M.toggle()
  if api.nvim_win_is_valid(state.win) then
    api.nvim_win_hide(state.win)
    return
  end

  local fresh = not api.nvim_buf_is_valid(state.buf)
  if fresh then
    state.buf = api.nvim_create_buf(false, true)
  end

  local width = math.floor(vim.o.columns * 0.8)
  local height = math.floor(vim.o.lines * 0.8)
  state.win = api.nvim_open_win(state.buf, true, {
    relative = "editor",
    width = width,
    height = height,
    col = math.floor((vim.o.columns - width) / 2),
    row = math.floor((vim.o.lines - height) / 2),
    style = "minimal",
    border = "rounded",
  })

  if fresh then
    vim.cmd.terminal()
  end
  vim.cmd.startinsert()
end

return M
