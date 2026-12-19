---@type LazyPluginSpec
local M = {
  "jakewvincent/mkdnflow.nvim",
  ft = "markdown",
}

-- TODO: This plugin should write more configurations
M.opts = {
  modules = {
    maps = false,
  },
}

return M
