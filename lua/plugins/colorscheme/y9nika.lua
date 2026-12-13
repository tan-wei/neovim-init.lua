---@type LazyPluginSpec
local M = {
  "y9san9/y9nika.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "y9nika",
    "y9nika-solar",
    "y9nika-contrast",
    "y9nika-less",
    "y9nika-pickme",
    "y9nika-coffee",
    "y9nika-gruber",
  }
end

return M
