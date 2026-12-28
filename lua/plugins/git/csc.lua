---@type LazyPluginSpec
local M = {
  "yus-works/csc.nvim",
  ft = { "gitcommit", "NeogitCommitMessage", "jjdescription" },
  cmd = "CSC",
  init = function()
    -- Prevent plugin/csc.lua from re-registering the `csc` provider into blink.cmp
    -- (already declared in lua/plugins/cmp/blink-cmp.lua for gitcommit/Neogit/jj).
    vim.g.loaded_commit_scope = 1
  end,
  opts = {},
  config = function(_, opts)
    local csc = require "csc"
    csc.setup(opts)

    local bufnr = vim.api.nvim_get_current_buf()
    if vim.bo[bufnr].filetype == "gitcommit" and not csc.initialized_buffers[bufnr] then
      csc.setup_commit_buffer(bufnr)
      csc.initialized_buffers[bufnr] = true
    end
  end,
}

return M
