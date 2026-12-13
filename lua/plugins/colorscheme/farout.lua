---@type LazyPluginSpec
local M = {
  "thallada/farout.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "farout",
    "farout-night",
    "farout-moon",
    "farout-storm",
  }
end

return M
