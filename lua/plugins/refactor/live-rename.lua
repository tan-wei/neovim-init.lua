---@type LazyPluginSpec
local M = {
  "saecki/live-rename.nvim",
  event = "LspAttach",
}

M.opts = {
  -- Large workspaces (e.g. 2,000+ module Rust crates or heavy C++23 TUs) can
  -- exceed the default 1500ms prepareRename/rename timeout while re-indexing,
  -- which live-rename otherwise misreports as "invalid position".
  request_timeout = 5000,
}

return M
