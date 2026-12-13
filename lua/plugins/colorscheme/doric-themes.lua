---@type LazyPluginSpec
local M = {
  "aymenhafeez/doric-themes.nvim",
  lazy = true,
}

M.init = function()
  require("util.colorschemes").register {
    "doric-copper",
    "doric-dark",
    "doric-fire",
    "doric-mermaid",
    "doric-obsidian",
    "doric-pine",
    "doric-plum",
    "doric-valley",
    "doric-water",
  }
end

return M
