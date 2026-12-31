---@type LazyPluginSpec
local M = {
  "stevearc/quicker.nvim",
  dependencies = {
    "kevinhwang91/nvim-bqf",
  },
  ft = "qf",
}

M.opts = {
  keys = {
    {
      ">",
      function()
        require("quicker").expand { before = 2, after = 2, add_to_existing = true }
      end,
      desc = "Expand quickfix context",
    },
    {
      "<",
      function()
        require("quicker").collapse()
      end,
      desc = "Collapse quickfix context",
    },
  },
  trim_leading_whitespace = "all",
  max_filename_width = function()
    return math.floor(math.min(50, vim.o.columns / 2))
  end,
}

return M
