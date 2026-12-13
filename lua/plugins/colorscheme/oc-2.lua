---@type LazyPluginSpec
local M = {
  "builtbyleo/oc-2.nvim",
  lazy = true,
}

M.config = true

M.init = function()
  require("util.colorschemes").register {
    "oc-2",
    "oc-2-noir",
  }
end

return M
