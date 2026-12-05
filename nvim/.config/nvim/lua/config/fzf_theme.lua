local M = {}

local DEFAULT_BAT = { dark = "Catppuccin Macchiato", light = "Catppuccin Latte" }

local function read_theme(bg)
  local f = io.open(vim.fs.normalize("~/.zshrc"))
  if not f then
    return { bat = DEFAULT_BAT[bg] }
  end
  local src = "\n" .. f:read("*a") .. "\n"
  f:close()

  local function var(name)
    return src:match("\n" .. name .. "=[\"']([^\n]-)[\"']\n")
  end

  local common = var("FZF_COMMON_OPTS") or ""
  local opts = var(bg:upper() .. "_FZF_OPTS")
  if opts then
    opts = opts:gsub("%${FZF_COMMON_OPTS}", function()
      return common
    end)
  end

  local body = src:match("\n_set_" .. bg .. "_theme%s*%(%s*%)%s*{(.-)\n}")
  local bat = body and body:match("BAT_THEME=[\"']([^\"'\n]+)")

  return { fzf = opts ~= "" and opts or nil, bat = bat or DEFAULT_BAT[bg] }
end

function M.update()
  local bg = vim.o.background
  if vim.env.FZF_THEME == bg then
    return
  end
  local theme = read_theme(bg)
  vim.env.FZF_DEFAULT_OPTS = theme.fzf
  vim.env.FZF_THEME = bg
  vim.env.BAT_THEME = theme.bat
end

return M
