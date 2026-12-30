---@type vim.lsp.Config
local M = {
  on_attach = function(client)
    -- Defer hover to basedpyright so hover popups are not duplicated.
    client.server_capabilities.hoverProvider = false
  end,
}

return M
