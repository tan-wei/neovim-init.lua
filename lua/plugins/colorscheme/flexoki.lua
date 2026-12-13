---@type LazyPluginSpec
local M = {
  "kepano/flexoki-neovim",
  name = "flexoki",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "flexoki-dark"
end

return M
