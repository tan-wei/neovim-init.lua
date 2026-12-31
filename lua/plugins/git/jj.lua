---@type LazyPluginSpec
local M = {
  "NicolasGB/jj.nvim",
  cmd = {
    "J",
    "Jdiff",
    "Jvdiff",
    "Jhdiff",
    "Jread",
    "Jedit",
    "Jtabedit",
    "Jsplit",
    "Jvsplit",
    "Jbrowse",
  },
}

M.opts = {
  editor = { auto_insert = true },
  -- Use codediff.nvim so multi-file and revision-history diffs work cleanly.
  diff = { backend = "codediff" },
  cmd = { confirm_destructive_actions = true },
}

return M
