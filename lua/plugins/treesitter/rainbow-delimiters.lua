---@type LazyPluginSpec
local M = {
  "HiPhish/rainbow-delimiters.nvim",
  event = "BufReadPre",
}

local function patch_vim_rainbow_query()
  -- Work around upstream mismatch when tree-sitter-vim fixes the legacy
  -- `dictionnary`/`dictionnary_entry` typo before rainbow-delimiters.nvim
  -- updates its bundled `queries/vim/rainbow-delimiters.scm`. No-op once the
  -- bundled query parses cleanly against the installed `vim` parser.
  if pcall(vim.treesitter.query.get, "vim", "rainbow-delimiters") then
    return
  end

  local files = vim.treesitter.query.get_files("vim", "rainbow-delimiters")
  if #files == 0 then
    return
  end

  local chunks = {}
  for _, path in ipairs(files) do
    local ok_read, lines = pcall(vim.fn.readfile, path)
    if ok_read and type(lines) == "table" then
      table.insert(chunks, table.concat(lines, "\n"))
    end
  end
  if #chunks == 0 then
    return
  end

  local patched =
    table.concat(chunks, "\n"):gsub("dictionnary_entry", "dictionary_entry"):gsub("dictionnary", "dictionary")

  if pcall(vim.treesitter.query.parse, "vim", patched) then
    vim.treesitter.query.set("vim", "rainbow-delimiters", patched)
  end
end

M.config = function()
  local rainbow_delimiters = require "rainbow-delimiters"
  patch_vim_rainbow_query()

  vim.g.rainbow_delimiters = {
    strategy = {
      [""] = rainbow_delimiters.strategy["global"],
      vim = rainbow_delimiters.strategy["local"],
    },
    query = {
      [""] = "rainbow-delimiters",
      lua = "rainbow-blocks",
    },
    highlight = {
      "RainbowDelimiterRed",
      "RainbowDelimiterYellow",
      "RainbowDelimiterBlue",
      "RainbowDelimiterOrange",
      "RainbowDelimiterGreen",
      "RainbowDelimiterViolet",
      "RainbowDelimiterCyan",
      "RainbowDelimiterRed",
      "RainbowDelimiterYellow",
      "RainbowDelimiterBlue",
      "RainbowDelimiterOrange",
      "RainbowDelimiterGreen",
      "RainbowDelimiterViolet",
      "RainbowDelimiterCyan",
    },
  }
end

return M
