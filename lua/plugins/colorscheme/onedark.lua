---@type LazyPluginSpec
local M = {
  "navarasu/onedark.nvim",
  lazy = true,
}

M.init = function()
  vim.g.onedark_config = {
    style = "warmer",
  }
  require("util.colorschemes").register "onedark"
end

return M
