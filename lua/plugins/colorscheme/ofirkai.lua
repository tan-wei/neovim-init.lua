---@type LazyPluginSpec
local M = {
  "ofirgall/ofirkai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "ofirkai"
end

return M
