---@type LazyPluginSpec
local M = {
  "jblandonsv/the-little-prince-themes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "littleprince",
    "littleprince-fox",
    "littleprince-rose",
  }
end

return M
