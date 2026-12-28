-- Remote project sync over rsync + OpenSSH (.nvim/deployment.lua).
-- Kept disabled until remote-sync workflow is needed; flip `enabled = true` to activate.
-- Note: if a project sets `upload_on_save = true` in `.nvim/deployment.lua`, also add
-- `event = "BufWritePost"` (or remove `cmd`-only lazy loading) so save triggers load it.
---@type LazyPluginSpec
local M = {
  "coffebar/transfer.nvim",
  enabled = false,
  cmd = {
    "TransferInit",
    "DiffRemote",
    "TransferUpload",
    "TransferDownload",
    "TransferDirDiff",
    "TransferRepeat",
  },
  opts = {},
}

return M
