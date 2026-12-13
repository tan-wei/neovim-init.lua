---@type LazyPluginSpec
local M = {
  "rashedint32/tidepool.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tidepool"
end

return M
