---@type LazyPluginSpec
local M = {
  "Bekaboo/dropbar.nvim",
  dependencies = {
    "nvim-tree/nvim-web-devicons",
  },
  event = { "BufReadPost", "BufNewFile" },
}

M.opts = {
  sources = {
    terminal = {
      show_current = true,
      name = function(buf)
        local name = vim.api.nvim_buf_get_name(buf)
        local toggleterm = package.loaded["toggleterm.terminal"]
        local term = toggleterm and select(2, toggleterm.identify(name)) or nil
        if term then
          return term.display_name or term.name
        else
          return name
        end
      end,
    },
  },
}

return M
