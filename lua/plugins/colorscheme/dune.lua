---@type LazyPluginSpec
local M = {
  "szammyboi/dune.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "dune",
    "arrakis",
    "caladan",
    "chapterhouse",
  }
end

return M
