---@type LazyPluginSpec
local M = {
  "katawful/kat.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "kat.nvim",
    "kat.nwim",
  }
end

return M
