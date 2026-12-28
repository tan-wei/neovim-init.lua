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

  require("luasnip.loaders.from_vscode").lazy_load()

  local snippets = require "user.snippets"

  for lang, snippet in pairs(snippets) do
    luasnip.add_snippets(lang, snippet)
  end

  luasnip.filetype_extend("NeogitCommitMessage", { "gitcommit" })
  luasnip.filetype_extend("jjdescription", { "gitcommit" })
end

return M
