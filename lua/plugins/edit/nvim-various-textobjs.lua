---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-various-textobjs",
  event = "VeryLazy",
}

M.keys = require("user.keymap.registry").lazy_keys "nvim-various-textobjs"

M.config = function()
  require("various-textobjs").setup {
    forwardLooking = {
      small = 5,
      big = 15,
    },
  }
end

return M
