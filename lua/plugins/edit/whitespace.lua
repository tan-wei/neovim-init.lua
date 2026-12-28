---@type LazyPluginSpec
local M = {
  "johnfrankmorgan/whitespace.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  require("whitespace-nvim").setup {
    highlight = "DiffDelete",
    ignored_filetypes = require("util.filetypes").ui_exclude { "nofile" },
    ignore_terminal = true,
  }
end

return M
