---@type LazyPluginSpec
local M = {
  "josstei/nami.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "nami"
end

M.config = true

return M
