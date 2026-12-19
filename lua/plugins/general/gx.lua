---@type LazyPluginSpec
local M = {
  "chrishrb/gx.nvim",
  cmd = { "Browse" },
  submodules = false,
}

M.init = function()
  vim.g.netrw_nogx = 1 -- disable netrw gx
end

M.opts = function()
  local os_util = require "util.os"
  if os_util.is_wsl() then
    return {
      open_browser_app = os_util.open_cmd(),
    }
  end

  return {}
end

return M
