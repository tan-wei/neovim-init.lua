---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-genghis",
  cmd = "Genghis",
}

M.opts = {
  fileOperations = {
    autoAddExt = true,
    ignoreInFolderSelection = {
      "/node_modules/",
      "/typings/",
      "/__pycache__/",
      "/target/",
      "/build/",
      "/dist/",
      "/doc/",
      "%.app/",
      "/%.",
    },
  },
}

return M
