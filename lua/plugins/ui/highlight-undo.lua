---@type LazyPluginSpec
local M = {
  "tzachar/highlight-undo.nvim",
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  duration = 1000,
  ignored_filetypes = require("util.filetypes").ui_exclude { "gitcommit", "gitrebase", "jjdescription" },
  ignore_cb = function(buf)
    local bo = vim.bo[buf]
    return bo.buftype ~= "" or not bo.modifiable or bo.bufhidden == "wipe"
  end,
}

return M
