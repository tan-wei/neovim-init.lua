---@type LazyPluginSpec
local M = {
  "danymat/neogen",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "L3MON4D3/LuaSnip",
  },
  cmd = "Neogen",
}

M.config = function()
  require("neogen").setup {
    snippet_engine = "luasnip",
    languages = {
      cpp = {
        template = {
          annotation_convention = "doxygen",
        },
      },
      c = {
        template = {
          annotation_convention = "doxygen",
        },
      },
    },
  }
end

return M
