---@type LazyPluginSpec
local M = {
  "art220/dancheong.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "dancheong-night",
    "dancheong-storm",
    "dancheong-mist",
  }
end

return M
