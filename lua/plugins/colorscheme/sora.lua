---@type LazyPluginSpec
local M = {
  "Aejkatappaja/sora",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register "sora"
end

M.opts = {
  transparent = false,
  italic_comments = true,

  on_colors = function(colors) end,

  on_highlights = function(hl, colors) end,
}

return M
