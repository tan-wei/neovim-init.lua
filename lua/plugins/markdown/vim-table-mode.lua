---@type LazyPluginSpec
local M = {
  "dhruvasagar/vim-table-mode",
  cmd = "TableModeToggle",
}

M.init = function()
  vim.g.table_mode_corner = require("util.project_config").get "table_mode_corner"
end

return M
