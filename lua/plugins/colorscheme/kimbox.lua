---@type LazyPluginSpec
local M = {
  "lmburns/kimbox",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "kimbox"
end

M.config = function()
  require("kimbox").load()
end

return M
