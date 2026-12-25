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
  event = {
    "InsertEnter",
  },
}

M.config = function()
  -- LuaSnip/plugin/luasnip.lua registers a BufWinEnter callback that calls
  -- require("luasnip.loaders"). When LuaSnip is lazy-loaded on CmdlineEnter
  -- (via blink.cmp) and `require("luasnip")` -> `luasnip.loaders` ->
  -- `luasnip.loaders.data` -> `autotable` calls `vim.F.if_nil` (deprecated on
  -- Neovim 0.14+), noice.nvim mounts a nui popup synchronously and fires
  -- BufWinEnter, re-entering require("luasnip.loaders") and crashing with
  -- "loop or previous error loading module 'luasnip.loaders'".
  -- Pause LuaSnip's own autocmd group until luasnip + loaders finish loading.
  vim.api.nvim_clear_autocmds { group = "_luasnip_lazy_load" }
  local ok, luasnip_or_err = pcall(function()
    local luasnip = require "luasnip"
    luasnip.config.setup {
      delete_check_events = "TextChanged",
      enable_autosnippets = true,
      region_check_events = "InsertEnter",
    }
    require("luasnip.loaders.from_vscode").lazy_load()
    return luasnip
  end)
  vim.api.nvim_create_autocmd({ "BufWinEnter", "FileType" }, {
    group = "_luasnip_lazy_load",
    callback = function(event)
      require("luasnip.loaders").load_lazy_loaded(tonumber(event.buf))
    end,
  })
  if not ok then
    error(luasnip_or_err)
  end

  local luasnip = luasnip_or_err
  local snippets = require "user.snippets"

  for lang, snippet in pairs(snippets) do
    luasnip.add_snippets(lang, snippet)
  end
end

return M
