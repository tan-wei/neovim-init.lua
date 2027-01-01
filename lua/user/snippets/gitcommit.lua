local luasnip = require "luasnip"
local s = luasnip.snippet
local i = luasnip.insert_node
local fmt = require("luasnip.extras.fmt").fmt

local function scoped_commit(trig, scope_placeholder, title_placeholder, desc)
  return s(
    { trig = trig, name = trig .. "(scope): commit", dscr = desc },
    fmt(trig .. "({}): {}", {
      i(1, scope_placeholder),
      i(2, title_placeholder),
    })
  )
end

local function breaking_commit(type_name, desc)
  local trig = type_name .. "!"
  return s(
    { trig = trig, name = trig .. " breaking commit", dscr = desc },
    fmt(type_name .. "({})!: {}", {
      i(1, "scope"),
      i(2, "title"),
    })
  )
end

local function plain_commit(trig, placeholder, desc)
  return s(
    { trig = trig, name = trig .. ": commit", dscr = desc },
    fmt(trig .. ": {}", {
      i(1, placeholder or "summary"),
    })
  )
end

local function area_commit(trig, desc)
  return plain_commit(trig, "summary", desc)
end

local function issue_footer(trig, keyword, desc)
  return s(
    { trig = trig, name = keyword .. " #issue", dscr = desc },
    fmt(keyword .. " #{}", {
      i(1, "issue"),
    })
  )
end

local function trailer(trig, label, desc)
  return s(
    { trig = trig, name = label, dscr = desc },
    fmt(label .. ": {} <{}>", {
      i(1, "name"),
      i(2, "email"),
    })
  )
end

local snippets = {
  -- Standard Conventional Commits type missing from friendly-snippets
  scoped_commit("revert", "scope", "reason", "Revert a previous commit"),

  -- Unscoped Conventional Commits variants (friendly-snippets only provides scoped forms)
  plain_commit("feat", "title", "New feature (without scope)"),
  plain_commit("fix", "title", "Bug fix (without scope)"),
  plain_commit("build", "title", "Build system or external dependencies (without scope)"),
  plain_commit("chore", "title", "Maintenance chore (without scope)"),
  plain_commit("ci", "title", "CI configuration or workflow (without scope)"),
  plain_commit("docs", "title", "Documentation update (without scope)"),
  plain_commit("style", "title", "Code formatting or style only (without scope)"),
  plain_commit("refactor", "title", "Code refactoring (without scope)"),
  plain_commit("perf", "title", "Performance improvement (without scope)"),
  plain_commit("test", "title", "Tests addition or fix (without scope)"),
  plain_commit("revert", "reason", "Revert a previous commit (without scope)"),

  -- Conventional Commits 1.0 breaking change shorthands
  breaking_commit("feat", "Breaking feature change"),
  breaking_commit("fix", "Breaking bug fix"),
  breaking_commit("refactor", "Breaking refactor"),
  breaking_commit("chore", "Breaking chore"),
  s(
    { trig = "breaking", name = "breaking change commit", dscr = "Breaking change header with BREAKING CHANGE footer" },
    fmt("{}({})!: {}\n\nBREAKING CHANGE: {}", {
      i(1, "feat"),
      i(2, "scope"),
      i(3, "title"),
      i(4, "details"),
    })
  ),

  -- High-frequency non-standard commit prefixes
  plain_commit("wip", "summary", "Work in progress checkpoint"),
  scoped_commit("hotfix", "scope", "summary", "Urgent hotfix"),
  scoped_commit("deps", "scope", "summary", "Dependency update"),
  plain_commit("deps", "summary", "Dependency update (without scope)"),
  s(
    { trig = "release", name = "release: version", dscr = "Release version commit" },
    fmt("release: v{}", {
      i(1, "0.1.0"),
    })
  ),
  plain_commit("bump", "target", "Version or dependency bump"),
  plain_commit("init", "summary", "Initial commit or bootstrap"),
  plain_commit("merge", "branch", "Merge commit summary"),
  scoped_commit("security", "scope", "summary", "Security fix"),
  scoped_commit("ops", "scope", "summary", "Operations or deployment change"),
  scoped_commit("infra", "scope", "summary", "Infrastructure change"),

  -- Issue reference footers
  issue_footer("closes", "Closes", "Close linked issue on merge"),
  issue_footer("fixes", "Fixes", "Fix and close linked issue on merge"),
  issue_footer("refs", "Refs", "Reference related issue"),

  -- Git trailers missing from friendly-snippets
  trailer("rb", "Reviewed-by", "Reviewed-by trailer"),
  trailer("tb", "Tested-by", "Tested-by trailer"),
  trailer("ab", "Acked-by", "Acked-by trailer"),
  trailer("rep", "Reported-by", "Reported-by trailer"),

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
