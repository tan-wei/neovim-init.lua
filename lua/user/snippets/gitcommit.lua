local luasnip = require "luasnip"
local s = luasnip.snippet
local i = luasnip.insert_node
local fmt = require("luasnip.extras.fmt").fmt

local function scoped_commit(trig, scope_placeholder, title_placeholder, desc)
  return s(
    { trig = trig, name = trig .. " commit", dscr = desc },
    fmt(trig .. "({}): {}", {
      i(1, scope_placeholder),
      i(2, title_placeholder),
    })
  )
end

local function area_commit(trig, desc)
  return s(
    { trig = trig, name = trig .. " commit", dscr = desc },
    fmt(trig .. ": {}", {
      i(1, "summary"),
    })
  )
end

local snippets = {
  -- Standard Conventional Commits type missing from friendly-snippets
  scoped_commit("revert", "scope", "reason", "Revert a previous commit"),

  -- LeetCode / algorithm repositories
  scoped_commit("solve", "id", "summary", "Solve problem commit (e.g. solve(0120): ...)"),
  scoped_commit("skip", "id", "reason", "Skip problem commit"),
  scoped_commit("retry", "id", "summary", "Retry problem commit"),

  -- Neovim config area prefixes
  area_commit("ui", "UI plugin or appearance change"),
  area_commit("plugins", "Plugin additions, removals, or updates"),
  area_commit("lsp", "LSP server or handler configuration"),
  area_commit("config", "General Neovim configuration"),
  area_commit("keymap", "Keymap registry or binding update"),
  area_commit("colorscheme", "Colorscheme addition or tuning"),
  area_commit("util", "Shared Lua utility module change"),
  area_commit("core", "Core startup or option change"),
  area_commit("session", "Session management change"),
  area_commit("cmp", "Completion engine or source change"),
  area_commit("dap", "Debug Adapter Protocol configuration"),
  area_commit("git", "Git or JJ integration change"),
  area_commit("formatter", "Formatter configuration"),
  area_commit("linter", "Linter configuration"),
  area_commit("treesitter", "Treesitter parser or query change"),
  area_commit("profile", "Performance tier profile change"),
  area_commit("terminal", "Terminal integration change"),
  area_commit("dashboard", "Dashboard layout or action change"),
  area_commit("autocommands", "Autocommand change"),
  area_commit("edit", "Editing plugin change"),
  area_commit("tool", "Tooling plugin change"),
  area_commit("media", "Media or icon plugin change"),
}

return snippets
