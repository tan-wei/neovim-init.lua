---@type LazyPluginSpec
local M = {
  "al3rez/darktooth.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darktooth"
end

return M
