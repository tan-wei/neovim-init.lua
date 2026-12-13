---@type LazyPluginSpec
local M = {
  "tanvirtin/monokai.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "monokai",
    "monokai_pro",
    "monokai_soda",
    "monokai_ristretto",
  }
end

return M
