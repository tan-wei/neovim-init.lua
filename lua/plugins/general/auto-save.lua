---@type LazyPluginSpec
local M = {
  "okuuva/auto-save.nvim",
  ft = {
    -- "markdown",
    "tex",
    "org",
    "txt",
  },
  cmd = "ASToggle",
}

M.config = function()
  require("auto-save").setup {
    enabled = true,
    trigger_events = {
      immediate_save = { "BufLeave", "FocusLost" },
      defer_save = { "InsertLeave", "TextChanged" },
      cancel_deferred_save = { "InsertEnter" },
    },
    condition = function(buf)
      local fn = vim.fn
      local utils = require "auto-save.utils.data"

      if fn.getbufvar(buf, "&modifiable") == 1 and utils.set_of(M.ft)[fn.getbufvar(buf, "&filetype")] then
        local undotree = vim.api.nvim_buf_call(buf, fn.undotree)
        if undotree.seq_last ~= undotree.seq_cur then
          return false
        end
        return true
      end

      return false
    end,
    write_all_buffers = false,
    debounce_delay = 135,
    noautocmd = false,
    lockmarks = false,
  }

  vim.api.nvim_create_autocmd("User", {
    group = vim.api.nvim_create_augroup("user_auto_save_notify", { clear = true }),
    pattern = "AutoSaveWritePost",
    desc = "Show timestamp message after auto-save writes a buffer",
    callback = function()
      vim.notify("AutoSave: saved at " .. vim.fn.strftime "%H:%M:%S", vim.log.levels.INFO)
    end,
  })
end

return M
