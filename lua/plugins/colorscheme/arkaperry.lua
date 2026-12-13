---@type LazyPluginSpec
local M = {
  "thearkabanerjee/arkaperry.nvim",
  dependencies = {
    "nvim-lualine/lualine.nvim",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "arkaperry"
end

M.opts = {
  statusline = true,
}

return M
