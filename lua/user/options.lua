local client = require "util.client"
local os_util = require "util.os"

---@type table<string, any>
local options = {
  backup = false, -- creates a backup file
  clipboard = "unnamedplus", -- allows neovim to access the system clipboard
  cmdheight = 2, -- more space in the neovim command line for displaying messages
  completeopt = { "menuone", "noselect" }, -- mostly just for cmp
  conceallevel = 0, -- so that `` is visible in markdown files
  fileencodings = "utf-8,gb18030,gbk,gb2312,utf-16le,utf-16be", -- fallback encodings when reading files
  hlsearch = true, -- highlight all matches on previous search pattern
  ignorecase = true, -- ignore case in search patterns
  mouse = "a", -- allow the mouse to be used in neovim
  mousemoveevent = true, -- enable mouse move event
  pumheight = 10, -- pop up menu height
  showmode = false, -- we don't need to see things like -- INSERT -- anymore
  showtabline = 2, -- always show tabs
  smartcase = true, -- smart case
  smartindent = true, -- make indenting smarter again
  splitbelow = true, -- force all horizontal splits to go below current window
  splitright = true, -- force all vertical splits to go to the right of current window
  swapfile = false, -- creates a swapfile
  termguicolors = client.supports_truecolor(), -- set term gui colors when terminal supports truecolor
  timeoutlen = 300, -- time to wait for a mapped sequence to complete (in milliseconds)
  undofile = true, -- enable persistent undo
  updatetime = 300, -- faster completion (4000ms default)
  writebackup = false, -- if a file is being edited by another program (or was written to file while editing with another program), it is not allowed to be edited
  expandtab = true, -- convert tabs to spaces
  shiftwidth = 2, -- the number of spaces inserted for each indentation
  tabstop = 2, -- insert 2 spaces for a tab
  cursorline = false, -- do not highlight the current line with native support
  cursorcolumn = false, -- do not highlight the current column with native support
  number = true, -- set numbered lines
  relativenumber = true, -- set relative numbered lines
  numberwidth = 2, -- set number column width to 2 {default 4}
  incsearch = true, -- enable incremental search
  laststatus = 2, -- always display statusline
  listchars = "tab:» ,nbsp:󰚌", -- show tabs with special icon
  background = "dark", -- dark background
  signcolumn = "yes", -- always show the sign column, otherwise it would shift the text each time
  wrap = true, -- display lines as one long line
  linebreak = true, -- companion to wrap, don't split words
  smoothscroll = true, -- scroll wrapped lines by screen line rather than jumping whole lines
  scrolloff = 8, -- minimal number of screen lines to keep above and below the cursor
  sidescrolloff = 8, -- minimal number of screen columns either side of cursor if wrap is `false`
  winborder = "rounded", -- default rounded border for Neovim floating windows (LSP hover/signature/diagnostics)
  whichwrap = "bs<>[]hl", -- which "horizontal" keys are allowed to travel to prev/next line
  foldcolumn = "auto:9", -- The width of a column on the side of the window to indicate folds
  foldlevel = 99, -- The higher the more fold regions are open
  foldlevelstart = 99, -- Avoid auto fold
  foldenable = true, -- Enable folding (start unfolded via foldlevelstart = 99)
  foldmethod = "expr", -- Use expression-based folding globally for all windows
  foldexpr = "v:lua.vim.treesitter.foldexpr()", -- Default to Tree-sitter fold expressions
  fillchars = [[eob: ,fold: ,foldopen:,foldsep:│,foldclose:]], -- Set for foldcolumn
  sessionoptions = "blank,buffers,curdir,folds,globals,help,tabpages,winsize,winpos,terminal,localoptions", -- Session save options
  textwidth = 512, -- Default text width
  spellfile = vim.fn.stdpath "config" .. "/spell/en.utf-8.add", -- Spell file
  title = true, -- Always print title
  display = "lastline", -- show partial wrapped lines instead of filling them with @
  titlestring = "Neovim @ [cwd: %{getcwd()}]", -- Dynamically print current directory
  -- jumpoptions = "stack", -- make jump stack
}

if os_util.is_windows() then
  -- NOTE: Make spellfile could contain ":"
  vim.o.isfname = vim.o.isfname .. ",:"
end

for k, v in pairs(options) do
  vim.opt[k] = v
end

-- vim.opt.shortmess = "ilmnrx"                        -- flags to shorten vim messages, see :help 'shortmess'
-- Options that use :append/:remove must stay outside the table
vim.opt.shortmess:append "c" -- don't give |ins-completion-menu| messages
vim.opt.iskeyword:append "-" -- hyphenated words recognized by searches
vim.opt.fillchars:append "lastline:…" -- show … instead of @@@ for truncated lines
vim.opt.formatoptions:remove { "c", "r", "o" } -- don't insert the current comment leader automatically for auto-wrapping comments using 'textwidth', hitting <Enter> in insert mode, or hitting 'o' or 'O' in normal mode.
vim.opt.runtimepath:remove "/usr/share/vim/vimfiles" -- separate vim plugins from neovim in case vim still in use

-- client related configure

if client.is_neovide() then
  require("user.neovide").setup()
elseif client.is_goneovim() then
  require("user.goneovim").setup()
end

-- Disable unused Neovim remote plugin host providers (no installed plugins
-- rely on node/perl/python3/ruby rplugins; avoids slow probes and checkhealth warnings).
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_python3_provider = 0
vim.g.loaded_ruby_provider = 0

-- other options
vim.g.rust_recommended_style = 0

-- clipboard related configuration
if client.is_ssh() then
  -- Over SSH with `clipboard=unnamedplus`, use write-only OSC 52 so yanks sync to
  -- the local clipboard while reads never hang on terminals that forbid OSC 52 paste
  -- (e.g. Windows Terminal or Alacritty with `osc52 = "OnlyCopy"`).
  local osc52 = require "vim.ui.clipboard.osc52"
  local function paste_from_unnamed()
    return { vim.fn.getreg('"', 1, true), vim.fn.getregtype '"' }
  end

  vim.g.clipboard = {
    name = "OSC 52 (write-only)",
    copy = {
      ["+"] = osc52.copy "+",
      ["*"] = osc52.copy "*",
    },
    paste = {
      ["+"] = paste_from_unnamed,
      ["*"] = paste_from_unnamed,
    },
  }
elseif os_util.is_wsl() and require("util.provider").executable_exist "win32yank.exe" then
  -- Prefer win32yank.exe over WSLg wl-copy/xclip across all WSL entry points
  -- (Windows Terminal, Windows WezTerm/Alacritty, and WSLg terminals) to avoid
  -- WSLg RDP clipboard bridge stalls and sync drops.
  local win32yank = require("util.provider").executable_path "win32yank.exe" or "win32yank.exe"
  if vim.fn.getftype(win32yank) == "link" then
    win32yank = vim.fn.resolve(win32yank)
  end

  vim.g.clipboard = {
    name = "win32yank-wsl",
    copy = {
      ["+"] = { win32yank, "-i", "--crlf" },
      ["*"] = { win32yank, "-i", "--crlf" },
    },
    paste = {
      ["+"] = { win32yank, "-o", "--lf" },
      ["*"] = { win32yank, "-o", "--lf" },
    },
    cache_enabled = 0,
  }
end
