local api, fn, o = vim.api, vim.fn, vim.o

local WIDTH_THRESHOLD = 120
local HL = "%#StatusLine#"
local HL_NC = "%#StatusLineNC#"
local FLAGS = " %( %m%r%) "
local LOCATION = "%10l:%-9c%3p%% "
local BRANCH = "          %#StlBranchIcon#\u{e725} " .. HL
local SPECIAL = { help = true, nofile = true, prompt = true, quickfix = true, terminal = true }
local DIAG_SIGNS = {
  "%#DiagnosticError#\u{ea87}  " .. HL,
  "%#DiagnosticWarn#\u{ea6c}  " .. HL,
  "%#DiagnosticInfo#\u{ea74}  " .. HL,
  "%#DiagnosticHint#\u{f0336} " .. HL,
}

local cache = {}
local icon_hls = {}
local last_win = api.nvim_get_current_win()
local insert_mode = false
local diag_stale = false
local redraw_pending = false

local function escape(s)
  return (s:gsub("%%", "%%%%"))
end

local function is_float(win)
  return api.nvim_win_get_config(win).relative ~= ""
end

local function redraw()
  if redraw_pending then
    return
  end
  redraw_pending = true
  vim.schedule(function()
    redraw_pending = false
    vim.cmd.redrawstatus({ bang = true })
  end)
end

local function set_icon_hl(src, name)
  local bg = api.nvim_get_hl(0, { name = "StatusLine", link = false }).bg
  local fg = api.nvim_get_hl(0, { name = src, link = false }).fg
  api.nvim_set_hl(0, name, { fg = fg, bg = bg })
end

local function icon_hl(src)
  local name = icon_hls[src]
  if not name then
    name = "StlIconActive_" .. src
    set_icon_hl(src, name)
    icon_hls[src] = name
  end
  return name
end

local function buf_info(buf)
  local name = api.nvim_buf_get_name(buf)
  local c = cache[buf]
  if c and c.name == name then
    return c
  end
  c = c or {}
  cache[buf] = c
  c.name = name
  c.path, c.tail, c.icon, c.icon_nc = "", "", "", ""
  if name == "" then
    return c
  end

  c.path = escape(fn.fnamemodify(name, ":~:."))
  c.tail = escape(fn.fnamemodify(name, ":t"))
  local icons = package.loaded["mini.icons"]
  if icons then
    local icon, hl = icons.get("file", name)
    if icon and hl then
      c.icon = " %#" .. icon_hl(hl) .. "#" .. icon .. HL
      c.icon_nc = " " .. icon
    end
  end
  return c
end

local function diagnostics(buf, c)
  if c.diag then
    return c.diag
  end
  local diag = package.loaded["vim.diagnostic"]
  if not diag then
    return ""
  end
  local counts = diag.count(buf)
  local parts = {}
  for sev = 1, 4 do
    if counts[sev] then
      parts[#parts + 1] = DIAG_SIGNS[sev] .. counts[sev]
    end
  end
  c.diag = table.concat(parts, " ")
  return c.diag
end

local function git_diff(buf)
  local d = vim.b[buf].gitsigns_status_dict
  if type(d) ~= "table" then
    return ""
  end
  local parts = {}
  if (d.added or 0) > 0 then
    parts[#parts + 1] = "%#GitSignsAdd#+" .. d.added .. HL
  end
  if (d.changed or 0) > 0 then
    parts[#parts + 1] = "%#DiagnosticWarn#~" .. d.changed .. HL
  end
  if (d.removed or 0) > 0 then
    parts[#parts + 1] = "%#DiagnosticError#-" .. d.removed .. HL
  end
  return #parts > 0 and " " .. table.concat(parts, " ") or ""
end

local function branch(buf)
  local head = vim.b[buf].gitsigns_head
  return (head and head ~= "") and BRANCH .. escape(head) or ""
end

function _G.Statusline(winid)
  local global = o.laststatus == 3
  local cur = api.nvim_get_current_win()
  if not winid or winid == 0 then
    winid = cur
  end
  local buf = api.nvim_win_get_buf(winid)
  local active = global or winid == cur or (winid == last_win and is_float(cur))

  local bt = vim.bo[buf].buftype
  if SPECIAL[bt] then
    local ft = vim.bo[buf].filetype
    return (active and HL or HL_NC) .. " " .. (ft ~= "" and ft or bt) .. "%="
  end

  local c = buf_info(buf)
  local narrow = (global and o.columns or api.nvim_win_get_width(winid)) < WIDTH_THRESHOLD
  local file = narrow and c.tail or c.path
  if not active then
    return HL_NC .. " " .. file .. "%<" .. c.icon_nc .. " %( %m%r%)"
  end
  return HL
    .. " "
    .. file
    .. "%<"
    .. c.icon
    .. FLAGS
    .. git_diff(buf)
    .. "%="
    .. diagnostics(buf, c)
    .. branch(buf)
    .. (narrow and " " or LOCATION)
end

local group = api.nvim_create_augroup("Statusline", { clear = true })
local function autocmd(event, opts)
  opts.group = group
  api.nvim_create_autocmd(event, opts)
end

local function invalidate_paths()
  for _, c in pairs(cache) do
    c.name = nil
  end
  redraw()
end

autocmd("WinEnter", {
  callback = function()
    local win = api.nvim_get_current_win()
    if not is_float(win) then
      last_win = win
    end
  end,
})

autocmd("BufWipeout", {
  callback = function(args)
    cache[args.buf] = nil
  end,
})

autocmd("DiagnosticChanged", {
  callback = function(args)
    if insert_mode then
      diag_stale = true
      return
    end
    local c = cache[args.buf]
    if c then
      c.diag = nil
      redraw()
    end
  end,
})

autocmd("InsertEnter", {
  callback = function()
    insert_mode = true
  end,
})

autocmd("InsertLeave", {
  callback = function()
    insert_mode = false
    if diag_stale then
      diag_stale = false
      for _, c in pairs(cache) do
        c.diag = nil
      end
      redraw()
    end
  end,
})

autocmd("DirChanged", { callback = invalidate_paths })

autocmd("User", {
  pattern = "LazyLoad",
  callback = function(args)
    if args.data == "mini.icons" then
      invalidate_paths()
    end
  end,
})

autocmd("ColorScheme", {
  callback = function()
    vim.schedule(function()
      for src, name in pairs(icon_hls) do
        set_icon_hl(src, name)
      end
      redraw()
    end)
  end,
})

autocmd({ "FileType", "TermOpen" }, {
  callback = function()
    redraw()
  end,
})

autocmd("User", {
  pattern = "GitSignsUpdate",
  callback = function()
    redraw()
  end,
})

o.statusline = "%!v:lua.Statusline(get(g:, 'statusline_winid', 0))"
