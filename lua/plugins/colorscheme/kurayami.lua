---@type LazyPluginSpec
local M = {
  "kevinm6/kurayami.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kurayami"
end

M.config = true

return M
