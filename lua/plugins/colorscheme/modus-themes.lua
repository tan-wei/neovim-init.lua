---@type LazyPluginSpec
local M = {
  "miikanissi/modus-themes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "modus",
    "modus_vivendi",
  }
end

return M
