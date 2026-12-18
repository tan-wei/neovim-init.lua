---@type LazyPluginSpec
local M = {
  "ChrisMakrutzki/hot-neon",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "hot-neon"
  require("util.colorschemes").register "hot-neon-soft"
end

return M
