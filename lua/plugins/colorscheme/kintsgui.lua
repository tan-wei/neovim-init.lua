---@type LazyPluginSpec
local M = {
  "metalelf0/kintsugi-nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "kintsugi-dark",
    "kintsugi-flared",
  }
end

return M
