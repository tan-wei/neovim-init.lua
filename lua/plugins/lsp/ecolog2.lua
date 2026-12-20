---@type LazyPluginSpec
local M = {
  "ph1losof/ecolog2.nvim",
  main = "ecolog",
  event = { "BufReadPre", "BufNewFile" },
  cmd = { "Ecolog" },
  build = function()
    if vim.fn.executable "ecolog-lsp" == 1 or vim.fn.executable "cargo" ~= 1 then
      return
    end

    local result = vim.system({ "cargo", "install", "ecolog-lsp" }, { text = true }):wait()
    if result.code ~= 0 then
      local details = result.stderr ~= "" and result.stderr or result.stdout
      error("cargo install ecolog-lsp failed: " .. (details ~= "" and details or ("exit code " .. result.code)))
    end
  end,
  opts = {},
  config = function(_, opts)
    if vim.fn.executable "ecolog-lsp" ~= 1 then
      return
    end

    require("ecolog").setup(opts)
  end,
}

return M
