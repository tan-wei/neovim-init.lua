---@type LazyPluginSpec
local M = {
  "azabiong/vim-highlighter",
  cmd = { "Hi", "HI" },
}

M.init = function()
  -- Keymaps are defined centrally under <leader>H* in lua/user/keymap/which_key.lua
  -- to avoid polluting Flash's f/t motions with vim-highlighter's default f<CR>/t<CR> maps.
  vim.g.HiMapKeys = 0
end

return M
