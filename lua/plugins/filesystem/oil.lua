---@type LazyPluginSpec
local M = {
  "stevearc/oil.nvim",
  dependencies = require("user.profile").at_least "medium" and {
    "nvim-tree/nvim-web-devicons",
    "ingur/fzf-oil.nvim",
  } or {
    "nvim-tree/nvim-web-devicons",
  },
  cmd = "Oil",
}

M.init = function()
  -- disable netrw at the very start of our init.lua
  vim.g.loaded_netrw = 1
  vim.g.loaded_netrwPlugin = 1
end

M.opts = function()
  local ok_fzf_oil, fzf_oil = pcall(require, "fzf-oil")
  return {
    default_file_explorer = false,
    show_hidden_files = true,
    columns = {
      "icon",
      "permissions",
      "size",
      "mtime",
    },
    float = ok_fzf_oil and fzf_oil.float or nil,
    preview_win = ok_fzf_oil and fzf_oil.preview_win or nil,
    constrain_cursor = "editable",
    watch_for_changes = true,
    keymaps = {
      ["q"] = "actions.close",
    },
    view_options = {
      show_hidden = true,
      is_hidden_file = function(name, bufnr)
        local m = name:match "^%."
        return m ~= nil
      end,
      is_always_hidden = function(name, bufnr)
        return name == "." or name == ".."
      end,
      highlight_filename = function(entry, is_hidden, is_link_target, is_link_orphan)
        return nil
      end,
    },
  }
end

return M
