---@type LazyPluginSpec
local M = {
  "m4xshen/hardtime.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
  },
  cmd = "Hardtime",
}

M.opts = {
  disabled_filetypes = require("util.filetypes").ui_exclude_set { "netrw", "oil" },
}

return M
