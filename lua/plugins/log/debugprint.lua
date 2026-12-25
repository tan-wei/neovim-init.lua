---@type LazyPluginSpec
local M = {
  "andrewferrier/debugprint.nvim",
  version = "*",
  event = { "BufReadPost", "BufNewFile" },
  cmd = "Debugprint",
}

M.opts = function()
  return {
    -- Keymaps are defined centrally under <leader>P* in lua/user/keymap/which_key.lua
    keymaps = {
      normal = {
        plain_below = false,
        plain_above = false,
        variable_below = false,
        variable_above = false,
        variable_below_alwaysprompt = false,
        variable_above_alwaysprompt = false,
        surround_plain = false,
        surround_variable = false,
        surround_variable_alwaysprompt = false,
        textobj_below = false,
        textobj_above = false,
        textobj_surround = false,
        toggle_comment_debug_prints = false,
        delete_debug_prints = false,
      },
      insert = {
        plain = false,
        variable = false,
      },
      visual = {
        variable_below = false,
        variable_above = false,
      },
    },
    picker = "fzf-lua",
    filetypes = require("util.debugprint_loggers").filetypes(),
  }
end

M.config = function(_, opts)
  require("debugprint").setup(opts)
end

return M
