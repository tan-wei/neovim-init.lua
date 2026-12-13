---@type LazyPluginSpec
local M = {
  "Abstract-IDE/Abstract-cs",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "abscs"
end

return M
