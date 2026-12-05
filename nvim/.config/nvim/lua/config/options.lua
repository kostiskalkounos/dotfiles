local g = vim.g
local o = vim.o

o.breakindent = true
o.cursorline = true
o.expandtab = true
o.fillchars = "eob: "
o.foldlevelstart = 99
o.ignorecase = true
o.inccommand = "split"
o.laststatus = 3
o.linebreak = true
o.list = true
o.modeline = false
o.mouse = "a"
o.number = true
o.pumheight = 15
o.relativenumber = true
o.ruler = false
o.shiftround = true
o.shiftwidth = 2
o.showmatch = true
o.showmode = false
o.sidescroll = 0
o.signcolumn = "yes"
o.smartcase = true
o.softtabstop = 2
o.spellcapcheck = ""
o.splitbelow = true
o.splitright = true
o.swapfile = false
o.tabstop = 2
o.termguicolors = true
o.timeout = false
o.undofile = true
o.updatetime = 300
o.virtualedit = "block"
o.wildignorecase = true
o.wildmode = "longest:full,full"
o.winborder = "rounded"
o.wrap = false

o.complete = ".,w,b"
o.completeopt = "fuzzy,menuone,noinsert,preview"
o.shada = "!,'100,<50,s10,h"
o.diffopt = "internal,filler,closeoff,indent-heuristic,inline:char,linematch:60,foldcolumn:0"
o.listchars = "tab:  ,extends:>,precedes:<,trail:·,nbsp:⎵"
o.isfname = o.isfname .. ",@-@"
o.shortmess = o.shortmess .. "c"
vim.opt.suffixes:remove(".h")
o.wildignore = table.concat({
  "*.o",
  "*.rej",
  "*.so",
  ".cache/*",
  ".clangd/*",
  ".venv/*",
  "node_modules/*",
  "package-lock.json",
  "yarn.lock",
}, ",")

g.loaded_node_provider = 0
g.loaded_perl_provider = 0
g.loaded_python3_provider = 0
g.loaded_ruby_provider = 0

vim.filetype.add({
  pattern = {
    ["Jenkinsfile.*"] = "groovy",
    ["Dockerfile.*"] = "dockerfile",
  },
})
