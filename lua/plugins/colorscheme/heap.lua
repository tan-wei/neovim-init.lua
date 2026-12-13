---@type LazyPluginSpec
local M = {
  "valonmulolli/heap.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "heap",
    "heap-dark",
  }
end

return M
