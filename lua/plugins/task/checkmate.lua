---@type LazyPluginSpec
local M = {
  "bngarren/checkmate.nvim",
  ft = "markdown",
}

M.opts = {
  files = {
    "todo.md",
  },
  keys = false,
  use_metadata_keymaps = false,
}

M.config = function(_, opts)
  require("checkmate").setup(opts)

  local registry = require "user.keymap.registry"
  local group = vim.api.nvim_create_augroup("user_checkmate_keymaps", { clear = true })

  local function attach_if_todo(bufnr)
    if vim.bo[bufnr].filetype ~= "markdown" then
      return
    end
    local name = vim.fs.basename(vim.api.nvim_buf_get_name(bufnr))
    if name == "todo.md" then
      registry.apply_buffer("checkmate.nvim", bufnr)
    end
  end

  vim.api.nvim_create_autocmd({ "FileType", "BufEnter" }, {
    group = group,
    pattern = { "markdown", "todo.md" },
    callback = function(event)
      attach_if_todo(event.buf)
    end,
  })

  attach_if_todo(vim.api.nvim_get_current_buf())
end

return M
