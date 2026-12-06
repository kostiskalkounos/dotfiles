local g = vim.g
local vimv = vim.v
local set = vim.keymap.set

local default = { silent = true }
local expr = { expr = true, silent = true }
local unique = { unique = true, silent = true }

g.mapleader = " "
g.maplocalleader = " "

local function toggle_numbers()
  local api = vim.api
  local on = not vim.wo.number
  vim.go.number, vim.go.relativenumber = on, on
  for _, win in ipairs(api.nvim_list_wins()) do
    if api.nvim_win_get_config(win).relative == "" and vim.bo[api.nvim_win_get_buf(win)].buftype == "" then
      vim.wo[win].number, vim.wo[win].relativenumber = on, on
    end
  end
end

set("n", "j", function() return vimv.count == 0 and "gj" or "j" end, expr)
set("n", "k", function() return vimv.count == 0 and "gk" or "k" end, expr)

set("n", "<leader>0", "<cmd>tabl<cr>", unique)
for i = 1, 9 do
  set("n", "<leader>" .. i, "<cmd>tabnext " .. i .. "<cr>", default)
end

set("i", "<M-bs>", "<C-W>", default)
set("n", "<esc>", "<cmd>nohlsearch<cr>", unique)
set("t", "<Esc>", "<C-\\><C-n>")
set({ "n", "t" }, "<C-;>", "<cmd>Fterm<cr>", default)

set("c", "<C-a>", "<Home>", unique)
set("c", "<C-e>", "<End>", unique)
set("c", "<C-n>", "<Down>", unique)
set("c", "<C-p>", "<Up>", unique)
set("c", "<M-b>", "<S-Left>", unique)
set("c", "<M-f>", "<S-Right>", unique)
set("ca", "Q", function() return (vim.fn.getcmdtype() == ":" and vim.fn.getcmdline() == "Q") and "q" or "Q" end, expr)

set("x", "<M-j>", ":m '>+1<cr>gv=gv", default)
set("x", "<M-k>", ":m '<-2<cr>gv=gv", default)

set("n", "<M-h>", "<cmd>vertical resize -2<cr>", unique)
set("n", "<M-j>", "<cmd>resize -2<cr>", unique)
set("n", "<M-k>", "<cmd>resize +2<cr>", unique)
set("n", "<M-l>", "<cmd>vertical resize +2<cr>", unique)

set({ "n", "x" }, "<C-j>", "<cmd>cnext<cr>", unique)
set({ "n", "x" }, "<C-k>", "<cmd>cprev<cr>", unique)
set({ "n", "x" }, "<C-h>", "<cmd>lprev<cr>", unique)
set({ "n", "x" }, "<C-l>", "<cmd>lnext<cr>", default)

set("x", "<", "<gv", default)
set("x", "<S-Tab>", "<gv", default)
set("x", "<Tab>", ">gv", default)
set("x", ">", ">gv", default)
set("x", "p", "P", default)

set("n", "<leader>H", "<cmd>wincmd H<cr>", default)
set("n", "<leader>J", "<cmd>wincmd J<cr>", default)
set("n", "<leader>K", "<cmd>wincmd K<cr>", default)
set("n", "<leader>L", "<cmd>wincmd L<cr>", default)
set("n", "<leader>h", "<cmd>wincmd h<cr>", default)
set("n", "<leader>j", "<cmd>wincmd j<cr>", default)
set("n", "<leader>k", "<cmd>wincmd k<cr>", default)
set("n", "<leader>l", "<cmd>wincmd l<cr>", default)

set("n", "<leader>'", "<cmd>vsp<cr>", unique)
set("n", "<leader>-", "<cmd>sp<cr>", unique)
set("n", "<leader>=", "<cmd>sp<cr>", unique)
set("n", "<leader>\\", "<cmd>vsp<cr>", unique)

set("n", "<leader>X", function() vim.ui.open(vim.fn.expand("%:p")) end, unique)
set("n", "<Leader>n", "<cmd>bn<cr>", unique)
set("n", "<Leader>p", "<cmd>bp<cr>", unique)
set("n", "<leader><leader>", "<C-^>", default)
set("n", "<leader>?", toggle_numbers, unique)
set("n", "<leader>C", "<cmd>%y+<cr>", default)
set("n", "<leader>w", "<cmd>w<cr>", unique)
set("n", "<leader>x", "<cmd>x<cr>", unique)
set("n", "<leader>z", "<cmd>setlocal spell! spelllang=en_us<cr>", unique)

set("n", "<leader>v", [["+p]], default)
set("x", "<leader>c", [["+y]], default)
set("x", "<leader>p", "p", default)
set("x", "<leader>v", [["+p]], default)

set("n", "<leader>E", "vip:sort iu<cr>", default)
set("n", "<leader>e", "vip:sort u<cr>", default)
set("x", "<leader>E", ":sort iu<cr>", default)
set("x", "<leader>e", ":sort u<cr>", default)

set("n", "<leader>B", "<cmd>Outline<cr>", unique)
set("n", "<leader>F", "<cmd>OpenInGHFileLines<cr>", unique)

set("n", "-", function() require("oil").open() end, unique)
set("n", "<leader>/", function() require("fzf-lua").lgrep_curbuf() end, unique)
set("n", "<leader>;", function() require("nvim-tree.api").tree.toggle() end, unique)
set("n", "<leader>A", function() require("fzf-lua").lines() end, unique)
set("n", "<leader>D", function() require("diffview").open({}) end, unique)
set("n", "<leader>G", function() require("gitsigns").blame() end, unique)
set("n", "<leader>Q", function() require("config.buffers").quit_all() end, unique)
set("n", "<leader>R", function() require("grug-far").open() end, unique)
set("n", "<leader>S", function() require("neogit").open() end, unique)
set("n", "<leader>Z", function() require("fzf-lua").zoxide() end, unique)
set("n", "<leader>a", function() require("fzf-lua").live_grep() end, unique)
set("n", "<leader>b", function() require("fzf-lua").undotree() end, unique)
set("n", "<leader>d", function() require("fzf-lua").resume() end, unique)
set("n", "<leader>f", function() require("nvim-tree.api").tree.open() end, unique)
set("n", "<leader>i", function() require("fzf-lua").buffers() end, unique)
set("n", "<leader>q", function() require("config.buffers").close_buffer() end, unique)
set("n", "<leader>s", function() require("fzf-lua").files() end, unique)
set("x", "<leader>R", function() require("grug-far").with_visual_selection() end, unique)
set("x", "<leader>a", function() require("fzf-lua").grep_visual() end, unique)

local function dap(method)
  return function()
    require("dap")[method]()
  end
end

local function dapui()
  require("dap")
  return require("dapui")
end

set("n", "<F1>", dap("step_over"), unique)
set("n", "<F2>", dap("step_into"), unique)
set("n", "<F3>", dap("step_out"), unique)
set("n", "<F4>", dap("step_back"), unique)
set("n", "<F5>", dap("continue"), unique)
set("n", "<F6>", function() dapui().toggle({ layout = 2 }) end, unique)
set("n", "<F7>", dap("toggle_breakpoint"), unique)
set("n", "<F8>", function() require("dap").set_breakpoint(vim.fn.input("Breakpoint condition: ")) end, unique)
set("n", "<F12>", function() require("dap").set_breakpoint(nil, nil, vim.fn.input("Log point message: ")) end, unique)

set({ "n", "x" }, "<leader>:", function()
  dapui().eval(nil, { enter = true })
  vim.schedule(function()
    vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "n", false)
  end)
end, unique)

set({ "n", "x" }, '<leader>"', function() dapui().elements.watches.add() end, unique)

local function toggle_format()
  vim.g.disable_autoformat = not vim.g.disable_autoformat
  vim.notify("Autoformat " .. (vim.g.disable_autoformat and "disabled" or "enabled"))
end

vim.api.nvim_create_user_command("FormatToggle", toggle_format, {})
set("n", "<leader>W", toggle_format, unique)
