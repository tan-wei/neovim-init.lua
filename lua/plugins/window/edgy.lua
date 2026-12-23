---@type LazyPluginSpec
local M = {
  "folke/edgy.nvim",
  event = "VeryLazy",
}

local function is_not_floating(_, win)
  return vim.api.nvim_win_get_config(win).relative == ""
end

M.opts = {
  animate = { enabled = false },
  left = {
    {
      title = "NvimTree",
      ft = "NvimTree",
      filter = is_not_floating,
      size = { width = 30 },
      pinned = true,
      open = "NvimTreeOpen",
      wo = {
        winbar = true,
        winfixwidth = true,
        signcolumn = "no",
        spell = false,
        wrap = false,
      },
    },
  },
  bottom = {
    {
      title = "QuickFix",
      ft = "qf",
      filter = is_not_floating,
      size = { height = 0.25 },
      wo = {
        winbar = true,
        winfixheight = true,
        number = true,
        relativenumber = false,
        signcolumn = "number",
        spell = false,
        wrap = false,
      },
    },
  },
  right = {
    {
      title = "Outline",
      ft = "Outline",
      filter = is_not_floating,
      size = { width = 60 },
      pinned = false,
      open = "Outline",
      wo = {
        winbar = true,
        winfixwidth = true,
        signcolumn = "no",
        spell = false,
        wrap = false,
      },
    },
    {
      title = "Undotree",
      ft = "undotree",
      filter = is_not_floating,
      size = { width = 60 },
    },
    {
      title = "Undotree Diff",
      ft = "diff",
      filter = function(buf, win)
        return is_not_floating(buf, win) and vim.b[buf].isUndotreeBuffer == 1
      end,
      size = { width = 60 },
    },
    {
      title = "Atone",
      ft = "atone",
      filter = function(buf, win)
        local core = package.loaded["atone.core"]
        return is_not_floating(buf, win) and core and buf == core._tree_buf
      end,
      size = { width = 60 },
    },
    {
      title = "Atone Diff",
      ft = "atone",
      filter = function(buf, win)
        local core = package.loaded["atone.core"]
        return is_not_floating(buf, win) and core and buf == core._auto_diff_buf
      end,
      size = { width = 60 },
    },
  },
}

return M
