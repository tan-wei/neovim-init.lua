---@type LazyPluginSpec
local M = {
  "elanmed/fzf-lua-frecency.nvim",
  dependencies = {
    "ibhagwan/fzf-lua",
  },
  event = "BufReadPost",
  cmd = "FzfLua",
}

M.config = function()
  require("fzf-lua-frecency").setup()
end

return M
