---@type LazyPluginSpec
local M = {
  "forest-nvim/sequoia.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "sequoia",
    "sequoia-night",
    "sequoia-fog",
    "sequoia-ember",
    "sequoia-moss",
  }
end

return M
