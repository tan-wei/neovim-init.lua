---@type LazyPluginSpec
local M = {
  "L3MON4D3/LuaSnip",
  version = "v2.*",
  build = function(plugin)
    if not require("util.os").is_windows() then
      local result = vim
        .system({ "make", "install_jsregexp" }, {
          cwd = (plugin and plugin.dir) or (vim.fn.stdpath "data" .. "/lazy/LuaSnip"),
          text = true,
        })
        :wait()
      if result.code ~= 0 then
        local details = result.stderr ~= "" and result.stderr or result.stdout
        error("LuaSnip make install_jsregexp failed: " .. (details ~= "" and details or ("exit code " .. result.code)))
      end
    end
  end,
  dependencies = {
    "rafamadriz/friendly-snippets",
  },
  -- Load before `noice.nvim` (`VeryLazy`): LuaSnip v2.5.0 triggers Neovim 0.14's
  -- `vim.F.if_nil` deprecation during `require("luasnip")` -> `luasnip.loaders`;
  -- if noice is already active, its nui popup fires `BufWinEnter` synchronously
  -- and re-enters `require("luasnip.loaders")`.
  lazy = false,
}

M.config = function()
  local luasnip = require "luasnip"

  luasnip.config.setup {
    delete_check_events = "TextChanged",
    enable_autosnippets = true,
    region_check_events = "InsertEnter",
  }

  require("luasnip.loaders.from_vscode").lazy_load()

  local snippets = require "user.snippets"

  for lang, snippet in pairs(snippets) do
    luasnip.add_snippets(lang, snippet)
  end
end

return M
