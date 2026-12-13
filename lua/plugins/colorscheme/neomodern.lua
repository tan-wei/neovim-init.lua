---@type LazyPluginSpec
local M = {
  "casedami/neomodern.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "iceclimber",
    "gyokuro",
    "hojicha",
    "roseprime",
  }
end

M.config = true

return M
