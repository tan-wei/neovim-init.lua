---@type LazyPluginSpec
local M = {
  "HiPhish/rainbow-delimiters.nvim",
  event = "BufReadPre",
}

-- Fallback `vim` query for tree-sitter-vim >= 0.8 (which fixed `dictionnary` ->
-- `dictionary`, added `literal_dictionary`/`parenthesized_expression`, and
-- removed direct `"("`/`)` tokens from unary/binary/ternary expressions).
-- Remove once HiPhish/rainbow-delimiters.nvim updates `queries/vim/rainbow-delimiters.scm`.
local VIM_V08_RAINBOW_QUERY = [[
(list
  "[" @delimiter
  "]" @delimiter) @container

(dictionary
  "{" @delimiter
  (dictionary_entry
    ":" @delimiter)?
  "}" @delimiter) @container

(literal_dictionary
  "#{" @delimiter
  (dictionary_entry
    ":" @delimiter)?
  "}" @delimiter) @container

(lambda_expression
  "{" @delimiter
  "}" @delimiter) @container

(call_expression
  "(" @delimiter
  ")" @delimiter) @container

(parameters
  "(" @delimiter
  ")" @delimiter) @container

(parenthesized_expression
  "(" @delimiter
  ")" @delimiter) @container
]]

local function patch_vim_rainbow_query()
  -- No-op when the bundled `queries/vim/rainbow-delimiters.scm` already parses
  -- cleanly (either older tree-sitter-vim or once upstream rainbow-delimiters
  -- catches up with tree-sitter-vim >= 0.8).
  local ok_get, existing = pcall(vim.treesitter.query.get, "vim", "rainbow-delimiters")
  if ok_get and existing then
    return
  end

  if pcall(vim.treesitter.query.parse, "vim", VIM_V08_RAINBOW_QUERY) then
    vim.treesitter.query.set("vim", "rainbow-delimiters", VIM_V08_RAINBOW_QUERY)
  end
end

M.config = function()
  local rainbow_delimiters = require "rainbow-delimiters"
  patch_vim_rainbow_query()
  require("util.rainbow").setup()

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
