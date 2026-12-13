---@type LazyPluginSpec
local M = {
  "jacoborus/tender.vim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tender"
end

return M
