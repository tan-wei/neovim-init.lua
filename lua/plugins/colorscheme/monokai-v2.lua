---@type LazyPluginSpec
local M = {
  "khoido2003/monokai-v2.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monokai-v2"
end

M.config = function()
  require("monokai-v2").setup()
end

return M
