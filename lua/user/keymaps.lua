---@type { setup: fun() }
local M = {}

local default_lsp_gr_maps = {
  { { "n", "x" }, "gra" },
  { "n", "gri" },
  { "n", "grn" },
  { "n", "grr" },
  { "n", "grt" },
  { "n", "grx" },
}

M.setup = function()
  -- Remove Neovim's default `gr*` LSP mappings so buffer-local `gr` triggers
  -- immediately without waiting for `timeoutlen`.
  for _, spec in ipairs(default_lsp_gr_maps) do
    pcall(vim.keymap.del, spec[1], spec[2])
  end

  require("user.keymap.registry").apply_plain()
end

return M
