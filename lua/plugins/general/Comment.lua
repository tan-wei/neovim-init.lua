---@type LazyPluginSpec
local M = {
  "numToStr/Comment.nvim",
  dependencies = require("user.profile").at_least "medium" and {
    "JoosepAlviste/nvim-ts-context-commentstring",
  } or {},
  event = { "BufReadPost", "BufNewFile" },
}

M.config = function()
  local ok_ts_ctx, ts_ctx = pcall(require, "ts_context_commentstring.integrations.comment_nvim")
  require("Comment").setup {
    mappings = false,
    pre_hook = ok_ts_ctx and ts_ctx.create_pre_hook() or nil,
  }
end

return M
