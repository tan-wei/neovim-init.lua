---@type LazyPluginSpec
local M = {
  "sam4llis/nvim-tundra",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "tundra"
end

return M
