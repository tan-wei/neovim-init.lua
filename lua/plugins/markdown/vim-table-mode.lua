---@type LazyPluginSpec
local M = {
  "dhruvasagar/vim-table-mode",
  cmd = {
    "TableModeToggle",
    "TableModeEnable",
    "TableModeDisable",
    "Tableize",
    "TableModeRealign",
    "TableSort",
  },
}

M.init = function()
  vim.g.table_mode_corner = require("util.project_config").get "table_mode_corner"
  -- Prevent global <leader>tt / <leader>T leakage and scope buffer-active
  -- table helpers under <localleader>t (unmapped automatically on disable).
  vim.g.table_mode_disable_tableize_mappings = 1
  vim.g.table_mode_map_prefix = "<localleader>t"
end

return M
