---@type LazyPluginSpec
local M = {
  "bullets-vim/bullets.vim",
  ft = "markdown",
}

M.init = function()
  local project_config = require "util.project_config"

  vim.g.bullets_enabled_file_types = project_config.get "bullets_enabled_file_types"
  vim.g.bullets_line_spacing = project_config.get "bullets_line_spacing"
  vim.g.bullets_pad_right = project_config.get "bullets_pad_right"
  vim.g.bullets_checkbox_partials_toggle = project_config.get "bullets_checkbox_partials_toggle"
  vim.g.bullets_checkbox_markers = project_config.get "bullets_checkbox_markers"
  vim.g.bullets_delete_last_bullet_if_empty = project_config.get "bullets_delete_last_bullet_if_empty"
  vim.g.bullets_auto_indent_after_colon = project_config.get "bullets_auto_indent_after_colon"
  vim.g.bullets_outline_levels = project_config.get "bullets_outline_levels"

  -- Disable upstream defaults (which bind `<leader>x` and collide with `<leader>x` effects).
  -- Keep explicit bullet editing keys here and manage `<localleader>x` via `user.keymap.buffer`.
  vim.g.bullets_set_mappings = 0
  vim.g.bullets_custom_mappings = {
    { "imap", "<cr>", "<Plug>(bullets-newline)" },
    { "inoremap", "<C-cr>", "<cr>" },
    { "nmap", "o", "<Plug>(bullets-newline)" },
    { "vmap", "gN", "<Plug>(bullets-renumber)" },
    { "nmap", "gN", "<Plug>(bullets-renumber)" },
    { "imap", "<C-t>", "<Plug>(bullets-demote)" },
    { "nmap", ">>", "<Plug>(bullets-demote)" },
    { "vmap", ">", "<Plug>(bullets-demote)" },
    { "imap", "<C-d>", "<Plug>(bullets-promote)" },
    { "nmap", "<<", "<Plug>(bullets-promote)" },
    { "vmap", "<", "<Plug>(bullets-promote)" },
  }
end

M.config = function()
  local enabled_filetypes = vim.g.bullets_enabled_file_types or { "markdown" }
  require("user.keymap.registry").attach_on_filetype("bullets.vim", enabled_filetypes)
end

return M
