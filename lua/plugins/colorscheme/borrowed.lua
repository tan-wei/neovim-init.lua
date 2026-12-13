---@type LazyPluginSpec
local M = {
  "myypo/borrowed.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "mayu",
    "shin",
  }
end

return M
