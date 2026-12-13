---@type LazyPluginSpec
local M = {
  "polirritmico/monokai-nightasty.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "monokai-nightasty"
end

return M
