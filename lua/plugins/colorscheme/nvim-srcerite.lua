---@type LazyPluginSpec
local M = {
  "https://codeberg.org/m15a/nvim-srcerite",
  dependencies = {
    "Iron-E/nvim-highlite",
  },
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "srcerite"
end

return M
