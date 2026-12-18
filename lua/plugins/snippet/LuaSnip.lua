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
  local luasnip = require "luasnip"

  luasnip.config.setup {
    delete_check_events = "TextChanged",
    enable_autosnippets = true,
    region_check_events = "InsertEnter",
  }

  -- Keep choice switching off Tab so it doesn't fight blink's menu navigation.
  -- Use plain function mappings here: the expr+fallback variant can interfere
  -- with select-mode choice cycling after snippet expansion.
  vim.keymap.set({ "i", "s" }, "<C-n>", function()
    if luasnip.choice_active() then
      luasnip.change_choice(1)
    else
      vim.api.nvim_feedkeys(vim.keycode "<C-n>", "n", false)
    end
  end, { silent = true, desc = "LuaSnip next choice" })

  vim.keymap.set({ "i", "s" }, "<C-p>", function()
    if luasnip.choice_active() then
      luasnip.change_choice(-1)
    else
      vim.api.nvim_feedkeys(vim.keycode "<C-p>", "n", false)
    end
  end, { silent = true, desc = "LuaSnip previous choice" })

  require("luasnip/loaders/from_vscode").lazy_load()

  local snippets = require "user.snippets"

  for lang, snippet in pairs(snippets) do
    luasnip.add_snippets(lang, snippet)
  end
end

return M
