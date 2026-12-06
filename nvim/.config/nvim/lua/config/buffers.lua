local M = {}

local function is_file_buf(buf)
  return vim.bo[buf].buflisted and vim.bo[buf].buftype == ""
end

local function display_name(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  return name ~= "" and vim.fn.fnamemodify(name, ":~:.") or ("Buffer " .. buf)
end

local function warn_unsaved(buf)
  vim.api.nvim_echo({ { "Unsaved changes in " .. display_name(buf), "WarningMsg" } }, true, {})
end

function M.close_buffer()
  local buf = vim.api.nvim_get_current_buf()

  if #vim.fn.win_findbuf(buf) > 1 then
    vim.api.nvim_win_close(0, false)
    return
  end

  if vim.bo[buf].modified then
    warn_unsaved(buf)
    return
  end

  if not is_file_buf(buf) then
    vim.cmd.quit()
    return
  end

  local others = vim.tbl_filter(function(b)
    return b ~= buf and is_file_buf(b)
  end, vim.api.nvim_list_bufs())
  if #others == 0 then
    vim.cmd.quit()
    return
  end

  local alt = vim.fn.bufnr("#")
  if alt > 0 and alt ~= buf and is_file_buf(alt) then
    vim.api.nvim_win_set_buf(0, alt)
  else
    vim.cmd.bprevious()
  end
  vim.api.nvim_buf_delete(buf, {})
end

function M.quit_all()
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].modified and vim.bo[buf].buftype == "" then
      vim.api.nvim_set_current_buf(buf)
      warn_unsaved(buf)
      return
    end
  end
  vim.cmd.qall()
end

return M
