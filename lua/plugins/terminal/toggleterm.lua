---@type LazyPluginSpec
local M = {
  "akinsho/toggleterm.nvim",
  cmd = {
    "ToggleTerm",
    "ToggleTermToggleAll",
    "ToggleTermSetName",
    "TermNew",
    "TermSelect",
    "TermExec",
  },
}

M.config = function()
  require("toggleterm").setup {
    size = 20,
    -- `<C-\>` is registered via `M.keys` (lua/user/keymap/lazy.lua) so lazy-loading
    -- works on first press without colliding with `open_mapping`.
    hide_numbers = true,
    shade_filetypes = {},
    shade_terminals = true,
    shading_factor = 2,
    start_in_insert = true,
    insert_mappings = true,
    persist_size = true,
    direction = "float",
    close_on_exit = true,
    shell = vim.o.shell,
    float_opts = {
      border = "curved",
      title_pos = "center",
      winblend = 0,
      highlights = {
        border = "Normal",
        background = "Normal",
      },
    },
  }

  local term_group = vim.api.nvim_create_augroup("user_toggleterm_keymaps", { clear = true })
  vim.api.nvim_create_autocmd("TermOpen", {
    group = term_group,
    pattern = "term://*toggleterm#*",
    callback = function(args)
      require("user.keymap.registry").apply_buffer("toggleterm.nvim", args.buf)
    end,
  })

  local Terminal = require("toggleterm.terminal").Terminal
  local lazygit = Terminal:new { cmd = "lazygit", hidden = true }

  function _LAZYGIT_TOGGLE()
    lazygit:toggle()
  end

  local node = Terminal:new { cmd = "node", hidden = true }

  function _NODE_TOGGLE()
    node:toggle()
  end

  local ncdu = Terminal:new { cmd = "ncdu", hidden = true }

  function _NCDU_TOGGLE()
    ncdu:toggle()
  end

  local htop = Terminal:new { cmd = "htop", hidden = true }

  function _HTOP_TOGGLE()
    htop:toggle()
  end

  local python = Terminal:new { cmd = "python", hidden = true }

  function _PYTHON_TOGGLE()
    python:toggle()
  end
end

M.keys = require("user.keymap.registry").lazy_keys "toggleterm.nvim"

return M
