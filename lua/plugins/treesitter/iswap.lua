---@type LazyPluginSpec
local M = {
  "mizlan/iswap.nvim",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
  },
  cmd = {
    "ISwap",
    "ISwapWith",
    "ISwapWithRight",
    "ISwapWithLeft",
    "IMove",
    "IMoveWith",
    "IMoveWithRight",
    "IMoveWithLeft",
    "ISwapNode",
    "ISwapNodeWith",
    "ISwapNodeWithRight",
    "ISwapNodeWithLeft",
    "IMoveNode",
    "IMoveNodeWith",
    "IMoveNodeWithRight",
    "IMoveNodeWithLeft",
  },
}

M.config = function()
  require("iswap").setup {
    flash_style = "simultaneous", -- 'sequential'
  }
end

return M
