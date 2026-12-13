---@type LazyPluginSpec
local M = {
  "armannikoyan/rusty",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "rusty"
end

M.opts = {}

return M
