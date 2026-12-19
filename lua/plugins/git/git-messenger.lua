---@type LazyPluginSpec
local M = {
  "rhysd/git-messenger.vim",
  cmd = { "GitMessenger" },
}

M.init = function()
  vim.g.git_messenger_no_default_mappings = true
end

return M
