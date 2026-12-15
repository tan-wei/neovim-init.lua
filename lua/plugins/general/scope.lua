---@type LazyPluginSpec
local M = {
  "tiagovla/scope.nvim",
  event = "VeryLazy",
  cmd = { "ScopeLoadState", "ScopeSaveState" },
}

M.config = function()
  require("scope").setup()
end

return M
