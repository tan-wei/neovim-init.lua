---@type LazyPluginSpec
local M = {
  "t-troebst/perfanno.nvim",
  dependencies = {
    "nvim-treesitter/nvim-treesitter",
    "ibhagwan/fzf-lua",
  },
  enabled = require("util.package").enabled_unix_only(),
  cmd = {
    "PerfLoadFlat",
    "PerfLoadCallGraph",
    "PerfLoadFlameGraph",
    "PerfLuaProfileStart",
    "PerfLuaProfileStop",
    "PerfCacheSave",
    "PerfCacheLoad",
    "PerfCacheDelete",
    "PerfPickEvent",
    "PerfCycleFormat",
    "PerfAnnotate",
    "PerfToggleAnnotations",
    "PerfAnnotateFunction",
    "PerfAnnotateSelection",
    "PerfHottestSymbols",
    "PerfHottestLines",
    "PerfHottestCallersFunction",
    "PerfHottestCallersSelection",
  },
}

M.config = true

return M
