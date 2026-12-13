---@type LazyPluginSpec
local M = {
  "nobbmaestro/nvim-andromeda",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "andromeda"
end

return M
