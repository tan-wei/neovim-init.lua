---@type LazyPluginSpec
local M = {
  "tiagovla/scope.nvim",
  event = { "BufReadPost", "BufNewFile" },
  cmd = { "ScopeLoadState", "ScopeSaveState" },
}

M.config = function()
  require("scope").setup()
end

return M
