---@type LazyPluginSpec
local M = {
  "https://codeberg.org/brargenzilian/darcula-solid.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "darcula-solid"
end

return M
