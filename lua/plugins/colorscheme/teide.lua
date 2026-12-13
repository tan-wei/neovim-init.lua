---@type LazyPluginSpec
local M = {
  "serhez/teide.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "teide-darker",
    "teide-dark",
    "teide-dimmed",
  }
end

M.config = true

return M
