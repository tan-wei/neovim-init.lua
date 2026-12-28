local M = {}

M.groups = {
  dashboard = { "alpha", "snacks_dashboard", "dashboard" },
  sidebar = { "NvimTree", "Outline", "atone", "undotree", "trouble", "Trouble" },
  picker = { "fzf", "fzflua_backdrop" },
  popup = { "noice", "notify", "WhichKey", "envinfo" },
  utility = { "qf", "help", "toggleterm", "lazy", "mason", "checkhealth", "lspinfo" },
  git_ui = { "fugitive", "neogit" },
  dap_ui = {
    "dapui_breakpoints",
    "dapui_stacks",
    "dapui_scopes",
    "dapui_console",
    "dapui_watches",
  },
  indent_extra = {
    "",
    "NeogitCommitMessage",
    "NeogitConsole",
    "NeogitLogView",
    "NeogitPopup",
    "NeogitStatus",
    "dap-repl",
    "dapui_hover",
    "dbui",
    "floaterm",
    "flutterToolsOutline",
    "fugitiveblame",
    "git",
    "gitcommit",
    "gitrebase",
    "log",
    "oil",
    "org",
    "orgagenda",
    "packer",
    "startify",
    "term",
    "vista",
  },
}

local DEFAULT_UI_GROUPS = {
  "dashboard",
  "sidebar",
  "picker",
  "popup",
  "utility",
  "git_ui",
  "dap_ui",
}

local INDENT_GROUPS = {
  "dashboard",
  "sidebar",
  "picker",
  "popup",
  "utility",
  "git_ui",
  "dap_ui",
  "indent_extra",
}

---@param groups? string[]
---@param extra? string[]
---@return string[]
function M.list(groups, extra)
  local seen = {}
  local out = {}
  local function add(ft)
    if not seen[ft] then
      seen[ft] = true
      out[#out + 1] = ft
    end
  end
  for _, name in ipairs(groups or DEFAULT_UI_GROUPS) do
    for _, ft in ipairs(M.groups[name] or {}) do
      add(ft)
    end
  end
  for _, ft in ipairs(extra or {}) do
    add(ft)
  end
  return out
end

---@param groups? string[]
---@param extra? string[]
---@return table<string, boolean>
function M.set(groups, extra)
  local map = {}
  for _, ft in ipairs(M.list(groups, extra)) do
    map[ft] = true
  end
  return map
end

---@param extra? string[]
---@return string[]
function M.ui_exclude(extra)
  return M.list(DEFAULT_UI_GROUPS, extra)
end

---@param extra? string[]
---@return table<string, boolean>
function M.ui_exclude_set(extra)
  return M.set(DEFAULT_UI_GROUPS, extra)
end

---@param extra? string[]
---@return string[]
function M.indent_exclude(extra)
  return M.list(INDENT_GROUPS, extra)
end

---@param extra? string[]
---@return table<string, boolean>
function M.indent_exclude_set(extra)
  return M.set(INDENT_GROUPS, extra)
end

return M
