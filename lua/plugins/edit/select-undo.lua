---@type LazyPluginSpec
local M = {
  "SunnyTamang/select-undo.nvim",
  cmd = { "SelectUndoLine", "SelectUndoSweep", "SelectUndoPartial" },
  opts = {
    -- `undofile` is already managed in `lua/user/options.lua`.
    persistent_undo = false,
    -- Mappings are registered under `<leader>u` in `lua/user/keymap/which_key.lua`
    -- to avoid overriding built-in Visual `gu`/`gU` case operators.
    mapping = false,
    line_mapping = "<leader>uu",
    sweep_mapping = "<leader>uU",
    partial_mapping = "<leader>uc",
  },
}

return M
