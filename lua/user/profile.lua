---@alias UserProfileTier "minimum"|"medium"|"full"

local M = {}

local TIER_RANK = {
  minimum = 1,
  medium = 2,
  full = 3,
}

local VALID_TIERS = { "minimum", "medium", "full" }

-- Curated colorscheme subsets (basenames under lua/plugins/colorscheme/).
-- In "full" mode, every file in lua/plugins/colorscheme/ is imported.
local COLORSCHEME_MINIMUM = {
  "tokyonight",
  "catppuccin",
  "kanagawa",
  "gruvbox",
  "rose-pine",
  "onedark",
}

local COLORSCHEME_MEDIUM = {
  "tokyonight",
  "catppuccin",
  "kanagawa",
  "gruvbox",
  "gruvbox-material",
  "rose-pine",
  "onedark",
  "nightfox",
  "everforest",
  "dracula",
  "nordic",
  "cyberdream",
  "melange",
  "sonokai",
  "monokai-pro",
}

-- Default tier by plugin directory under lua/plugins/<dir>/.
-- Any directory not listed here defaults to "full".
---@type table<string, UserProfileTier>
local DIR_DEFAULT_TIER = {
  buffer = "medium",
  ["c++"] = "medium",
  cmp = "minimum",
  ["code-runner"] = "medium",
  color = "full",
  config = "medium",
  csv = "medium",
  dap = "medium",
  edit = "medium",
  filesystem = "medium",
  formatter = "medium",
  general = "medium",
  git = "medium",
  indent = "medium",
  keymap = "medium",
  latex = "full",
  linter = "medium",
  log = "medium",
  lsp = "medium",
  markdown = "medium",
  marks = "medium",
  media = "full",
  miscellaneous = "minimum",
  motion = "minimum",
  project = "medium",
  python = "medium",
  quickfix = "minimum",
  refactor = "medium",
  register = "full",
  rust = "medium",
  search = "medium",
  snippet = "medium",
  statusline = "minimum",
  task = "medium",
  terminal = "medium",
  test = "medium",
  tool = "full",
  treesitter = "medium",
  typst = "full",
  ui = "full",
  window = "full",
}

-- Per-plugin tier overrides keyed by "<dir>/<stem>" (filename without ".lua").
---@type table<string, UserProfileTier>
local PLUGIN_TIER = {
  -- buffer
  ["buffer/bufferline"] = "minimum",
  ["buffer/buffer_manager"] = "full",

  -- c++
  ["c++/ccls"] = "full",
  ["c++/classlayout"] = "full",

  -- code-runner
  ["code-runner/iron"] = "full",
  ["code-runner/sniprun"] = "full",

  -- config
  ["config/nvim-config-local"] = "minimum",

  -- edit
  ["edit/nvim-autopairs"] = "minimum",
  ["edit/nvim-surround"] = "minimum",
  ["edit/vim-repeat"] = "minimum",
  ["edit/suda"] = "minimum",
  ["edit/comment-box"] = "full",
  ["edit/esqueleto"] = "full",
  ["edit/hexmode"] = "full",
  ["edit/tabular"] = "full",
  ["edit/vim-abolish"] = "full",
  ["edit/vim-easy-align"] = "full",
  ["edit/vim-header"] = "full",
  ["edit/vim-markup"] = "full",
  ["edit/vim-spellsync"] = "full",
  ["edit/todo-comments"] = "full",
  ["edit/venn"] = "full",

  -- filesystem
  ["filesystem/oil"] = "minimum",
  ["filesystem/nvim-tree"] = "minimum",
  ["filesystem/zoxide"] = "minimum",

  -- general
  ["general/Comment"] = "minimum",
  ["general/colorscheme-randomizer"] = "minimum",
  ["general/auto-save"] = "full",
  ["general/nvim-fundo"] = "full",
  ["general/twilight"] = "full",
  ["general/vim-scriptease"] = "full",

  -- git
  ["git/gitsigns"] = "minimum",
  ["git/vim-fugitive"] = "minimum",
  ["git/git-blame"] = "full",
  ["git/git-messenger"] = "full",
  ["git/advanced-git-search"] = "full",
  ["git/difftastic"] = "full",
  ["git/gv"] = "full",
  ["git/vgit"] = "full",
  ["git/vim-flog"] = "full",

  -- indent
  ["indent/guess-indent"] = "minimum",
  ["indent/indent-blankline"] = "minimum",
  ["indent/hlchunk"] = "full",
  ["indent/nvim-ufo"] = "full",

  -- keymap
  ["keymap/which-key"] = "minimum",
  ["keymap/demicolon"] = "minimum",
  ["keymap/key-analyzer"] = "full",

  -- lsp (heavy background LSP / visual add-ons kept in full)
  ["lsp/ecolog2"] = "full",
  ["lsp/symbol-usage"] = "full",
  ["lsp/hlargs"] = "full",
  ["lsp/neodim"] = "full",
  ["lsp/lsp_signature"] = "full",
  ["lsp/goto-preview"] = "full",
  ["lsp/aerial"] = "full",
  ["lsp/namu"] = "full",
  ["lsp/nvim-navbuddy"] = "full",
  ["lsp/meow.yarn"] = "full",

  -- markdown
  ["markdown/headlines"] = "full",
  ["markdown/mdmath"] = "full",
  ["markdown/mkdnflow"] = "full",
  ["markdown/nvim-FeMaco"] = "full",
  ["markdown/img-clip"] = "full",
  ["markdown/obsidian"] = "full",
  ["markdown/render-markdown"] = "full",

  -- marks
  ["marks/high-str"] = "full",
  ["marks/vim-highlighter"] = "full",
  ["marks/vim-mark"] = "full",

  -- motion
  ["motion/treewalker"] = "medium",

  -- refactor
  ["refactor/refactoring"] = "full",

  -- search
  ["search/fzf-lua"] = "minimum",
  ["search/nvim-hlslens"] = "minimum",
  ["search/muren"] = "full",
  ["search/wayfinder"] = "full",

  -- snippet
  ["snippet/luasnip-latex-snippets"] = "full",

  -- statusline
  ["statusline/nvim-gitstatus"] = "medium",

  -- terminal
  ["terminal/toggleterm"] = "minimum",
  ["terminal/kitty-scrollback"] = "full",
  ["terminal/ghostty"] = "full",
  ["terminal/zj-theme"] = "full",

  -- tool
  ["tool/gpg"] = "medium",
  ["tool/videre"] = "medium",

  -- treesitter (continuous cursor/redraw AST add-ons kept in full)
  ["treesitter/rainbow-delimiters"] = "full",
  ["treesitter/nvim-treesitter-context"] = "full",
  ["treesitter/nvim_context_vt"] = "full",
  ["treesitter/vim-illuminate"] = "full",
  ["treesitter/nvim-treesitter-endwise"] = "full",
  ["treesitter/vim-doge"] = "full",

  -- ui (lightweight non-animated helpers allowed in medium)
  ["ui/snipe"] = "medium",
  ["ui/neovim-gui-shim"] = "medium",
}

local function to_set(list)
  local set = {}
  if type(list) == "table" then
    for _, item in ipairs(list) do
      if type(item) == "string" and item ~= "" then
        set[item] = true
      end
    end
  end
  return set
end

local COLOR_MIN_SET = to_set(COLORSCHEME_MINIMUM)
local COLOR_MED_SET = to_set(COLORSCHEME_MEDIUM)

local cached_local = nil
local cached_disabled_set = nil
local cached_extra_set = nil
local cached_loaded = false
local cached_tier = nil
local cached_source = nil

---@return table<string, any>
function M.local_overrides()
  if cached_loaded then
    return cached_local
  end
  cached_loaded = true
  cached_local = {}
  cached_disabled_set = {}
  cached_extra_set = {}

  local local_path = vim.fs.joinpath(vim.fn.stdpath "config", "lua", "user", "local.lua")
  if not vim.uv.fs_stat(local_path) then
    return cached_local
  end

  local ok, result = pcall(dofile, local_path)
  if ok and type(result) == "table" then
    cached_local = result
    cached_disabled_set = to_set(result.disabled_plugins)
    cached_extra_set = to_set(result.extra_plugins)
  elseif not ok then
    vim.schedule(function()
      vim.notify("Failed to load lua/user/local.lua: " .. tostring(result), vim.log.levels.WARN, {
        title = "Profile",
      })
    end)
  end

  return cached_local
end

---@param value any
---@return UserProfileTier?
local function normalize_tier(value)
  if type(value) ~= "string" then
    return nil
  end
  local lowered = vim.trim(value):lower()
  if TIER_RANK[lowered] then
    return lowered --[[@as UserProfileTier]]
  end
  return nil
end

---@return UserProfileTier, "env"|"local"|"default"
function M.resolve()
  if cached_tier and cached_source then
    return cached_tier, cached_source
  end

  local env_raw = vim.env.NVIM_TIER
  if type(env_raw) == "string" and env_raw ~= "" then
    local env_tier = normalize_tier(env_raw)
    if env_tier then
      cached_tier, cached_source = env_tier, "env"
      return cached_tier, cached_source
    end
    vim.schedule(function()
      vim.notify_once(
        string.format("Invalid NVIM_TIER=%q (expected minimum|medium|full); falling back", env_raw),
        vim.log.levels.WARN,
        { title = "Profile" }
      )
    end)
  end

  local local_cfg = M.local_overrides()
  if local_cfg.profile ~= nil then
    local local_tier = normalize_tier(local_cfg.profile)
    if local_tier then
      cached_tier, cached_source = local_tier, "local"
      return cached_tier, cached_source
    end
    vim.schedule(function()
      vim.notify_once(
        string.format(
          "Invalid profile=%q in lua/user/local.lua (expected minimum|medium|full)",
          tostring(local_cfg.profile)
        ),
        vim.log.levels.WARN,
        { title = "Profile" }
      )
    end)
  end

  cached_tier, cached_source = "full", "default"
  return cached_tier, cached_source
end

---@return UserProfileTier
function M.current()
  local tier = M.resolve()
  return tier
end

---@return "env"|"local"|"default"
function M.source()
  local _, src = M.resolve()
  return src
end

---@param tier UserProfileTier
---@return boolean
function M.at_least(tier)
  local current = M.current()
  return (TIER_RANK[current] or 3) >= (TIER_RANK[tier] or 3)
end

---@return boolean
function M.is_minimum()
  return M.current() == "minimum"
end

---@return boolean
function M.is_medium()
  return M.current() == "medium"
end

---@return boolean
function M.is_full()
  return M.current() == "full"
end

---@param dir string
---@param stem string
---@return UserProfileTier
function M.spec_tier(dir, stem)
  if dir == "colorscheme" then
    if COLOR_MIN_SET[stem] then
      return "minimum"
    end
    if COLOR_MED_SET[stem] then
      return "medium"
    end
    return "full"
  end

  local key = dir .. "/" .. stem
  return PLUGIN_TIER[key] or DIR_DEFAULT_TIER[dir] or "full"
end

---@param dir string
---@param stem string
---@return boolean
function M.spec_enabled(dir, stem)
  M.local_overrides()
  local key = dir .. "/" .. stem

  if cached_disabled_set[key] then
    return false
  end

  if cached_extra_set[key] then
    return true
  end

  return M.at_least(M.spec_tier(dir, stem))
end

--- Build lazy.nvim import specs filtered by the active profile tier.
--- In "full" mode with no per-machine disabled_plugins, returns directory imports
--- directly for 100% identical behavior to the standard layout.
---@param dirs string[]
---@return table[]
function M.build_lazy_specs(dirs)
  local local_cfg = M.local_overrides()
  local has_disabled = type(local_cfg.disabled_plugins) == "table" and #local_cfg.disabled_plugins > 0

  if M.is_full() and not has_disabled then
    local specs = {}
    for _, dir in ipairs(dirs) do
      specs[#specs + 1] = { import = "plugins." .. dir }
    end
    return specs
  end

  local plugins_root = vim.fs.joinpath(vim.fn.stdpath "config", "lua", "plugins")
  local specs = {}

  for _, dir in ipairs(dirs) do
    local dir_path = vim.fs.joinpath(plugins_root, dir)
    local handle = vim.uv.fs_scandir(dir_path)
    if handle then
      local stems = {}
      while true do
        local name, ftype = vim.uv.fs_scandir_next(handle)
        if not name then
          break
        end
        if (ftype == "file" or ftype == "link") and name:sub(-4) == ".lua" then
          local stem = name:sub(1, -5)
          if M.spec_enabled(dir, stem) then
            stems[#stems + 1] = stem
          end
        end
      end
      table.sort(stems)
      for _, stem in ipairs(stems) do
        specs[#specs + 1] = { import = "plugins." .. dir .. "." .. stem }
      end
    end
  end

  return specs
end

local PLUGIN_ALIASES = {
  hlslens = "nvim-hlslens",
  ["mini.operators"] = "mini.nvim",
  ["mini.splitjoin"] = "mini.nvim",
  ["mini.jump2d"] = "mini.nvim",
  ["mini.visits"] = "mini.nvim",
  ["mini.cmdline"] = "mini.nvim",
}

-- Which-key prefix -> minimum tier required (matches lhs == prefix or subkeys).
---@type table<string, UserProfileTier>
local WHICH_KEY_PREFIX_TIER = {
  ["gz"] = "full",
  ["cr"] = "medium",
  ["gCr"] = "medium",
  ["<leader>a"] = "medium",
  ["<leader>bO"] = "medium",
  ["<leader>C"] = "medium",
  ["<leader>Ch"] = "full",
  ["<leader>D"] = "medium",
  ["<leader>d"] = "full",
  ["<leader>E"] = "medium",
  ["<leader>G"] = "medium",
  ["<leader>gv"] = "full",
  ["<leader>H"] = "full",
  ["<leader>j"] = "medium",
  ["<leader>L"] = "medium",
  ["<leader>l"] = "medium",
  ["<leader>lR"] = "full",
  ["<leader>M"] = "medium",
  ["<leader>m"] = "medium",
  ["<leader>n"] = "medium",
  ["<leader>o"] = "medium",
  ["<leader>P"] = "medium",
  ["<leader>p"] = "full",
  ["<leader>q"] = "full",
  ["<leader>R"] = "full",
  ["<leader>r"] = "medium",
  ["<leader>t"] = "medium",
  ["<leader>u"] = "medium",
  ["<leader>V"] = "full",
  ["<leader>v"] = "medium",
  ["<leader>W"] = "full",
  ["<leader>w"] = "medium",
  ["<leader>x"] = "full",
  ["<leader>y"] = "medium",
  ["<leader><Up>"] = "medium",
  ["<leader><Down>"] = "medium",
  ["<leader>["] = "medium",
  ["<leader>]"] = "medium",
  ["<localleader>h"] = "full",
  ["<localleader>l"] = "full",
  ["<localleader>o"] = "medium",
  ["<localleader>p"] = "minimum",
  ["<localleader>T"] = "medium",
  ["<localleader>t"] = "medium",
}

-- Exact which-key lhs -> minimum tier required (for individual leaves inside
-- shared groups like `<leader><leader>`, `<leader>b`, `<leader>g`, `<leader>s`).
---@type table<string, UserProfileTier>
local WHICH_KEY_EXACT_TIER = {
  ["[r"] = "medium",
  ["]r"] = "medium",
  ["<leader><leader>a"] = "medium",
  ["<leader><leader>b"] = "full",
  ["<leader><leader>g"] = "medium",
  ["<leader><leader>o"] = "medium",
  ["<leader><leader>r"] = "medium",
  ["<leader><leader>t"] = "medium",
  ["<leader>bm"] = "full",
  ["<leader>bM"] = "medium",
  ["<leader>CD"] = "full",
  ["<leader>GD"] = "full",
  ["<leader>GP"] = "full",
  ["<leader>gC"] = "medium",
  ["<leader>gD"] = "medium",
  ["<leader>gh"] = "medium",
  ["<leader>gH"] = "medium",
  ["<leader>gl"] = "medium",
  ["<leader>gm"] = "full",
  ["<leader>gn"] = "medium",
  ["<leader>S"] = "medium",
  ["<leader>sy"] = "medium",
  ["<leader>sg"] = "medium",
  ["<leader>sf"] = "medium",
  ["<leader>si"] = "medium",
  ["<leader>sd"] = "medium",
  ["<leader>so"] = "medium",
  ["<leader>st"] = "full",
}

--- Check whether a lazy plugin name (or registry group plugin identifier) is
--- active under the current profile.
---@param plugin_name string?
---@return boolean
function M.is_plugin_active(plugin_name)
  if M.is_full() then
    return true
  end
  if not plugin_name or plugin_name == "" or plugin_name == "core" then
    return true
  end
  if plugin_name == "lsp" or plugin_name == "jj_status" then
    return M.at_least "medium"
  end

  local resolved = PLUGIN_ALIASES[plugin_name] or plugin_name
  local ok, lazy_cfg = pcall(require, "lazy.core.config")
  if ok and lazy_cfg and lazy_cfg.plugins then
    if lazy_cfg.plugins[resolved] ~= nil then
      return true
    end
    local resolved_lower = resolved:lower()
    local bare_lower = resolved_lower:gsub("%.nvim$", ""):gsub("%.lua$", "")
    for name, _ in pairs(lazy_cfg.plugins) do
      local name_lower = name:lower()
      if name_lower == resolved_lower or name_lower:gsub("%.nvim$", ""):gsub("%.lua$", "") == bare_lower then
        return true
      end
    end
    return false
  end
  return true
end

---@param lhs string?
---@return boolean
function M.is_which_key_lhs_active(lhs)
  if M.is_full() or type(lhs) ~= "string" then
    return true
  end

  local exact_tier = WHICH_KEY_EXACT_TIER[lhs]
  if exact_tier and not M.at_least(exact_tier) then
    return false
  end

  -- Check the most specific matching prefix (e.g. `<leader>lR` before `<leader>l`).
  local best_len = 0
  local best_tier = nil
  for prefix, tier in pairs(WHICH_KEY_PREFIX_TIER) do
    if #prefix > best_len and vim.startswith(lhs, prefix) then
      best_len = #prefix
      best_tier = tier
    end
  end
  if best_tier then
    return M.at_least(best_tier)
  end

  return true
end

function M.info()
  local tier, src = M.resolve()
  local lines = {
    string.format("Profile: %s (source: %s)", tier, src),
  }

  local ok_lazy, lazy = pcall(require, "lazy")
  if ok_lazy and lazy then
    local stats = lazy.stats()
    lines[#lines + 1] = string.format("Plugins: %d registered (%d loaded)", stats.count or 0, stats.loaded or 0)
  end

  local schemes = require("util.colorschemes").all()
  lines[#lines + 1] = string.format("Colorschemes: %d registered", #schemes)

  local local_path = vim.fs.joinpath(vim.fn.stdpath "config", "lua", "user", "local.lua")
  lines[#lines + 1] =
    string.format("Local file: %s (%s)", local_path, vim.uv.fs_stat(local_path) and "present" or "absent")

  vim.notify(table.concat(lines, "\n"), vim.log.levels.INFO, { title = "ProfileInfo" })
end

---@param tier string
function M.set_local_profile(tier)
  local normalized = normalize_tier(tier)
  if not normalized then
    vim.notify("Invalid profile: " .. tostring(tier) .. " (expected: minimum, medium, full)", vim.log.levels.ERROR, {
      title = "ProfileSet",
    })
    return
  end

  local local_path = vim.fs.joinpath(vim.fn.stdpath "config", "lua", "user", "local.lua")
  local existing = {}
  if vim.uv.fs_stat(local_path) then
    local ok, tbl = pcall(dofile, local_path)
    if ok and type(tbl) == "table" then
      existing = vim.deepcopy(tbl)
    end
  end
  existing.profile = normalized

  local keys = vim.tbl_keys(existing)
  table.sort(keys, function(a, b)
    if a == "profile" then
      return true
    end
    if b == "profile" then
      return false
    end
    return a < b
  end)

  local out = {
    "-- Machine-local Neovim overrides (gitignored; managed by :ProfileSet)",
    "return {",
  }
  for _, k in ipairs(keys) do
    local formatted = vim.inspect(existing[k]):gsub("\n", "\n  ")
    local entry = string.format("  %s = %s,", k, formatted)
    for _, line in ipairs(vim.split(entry, "\n", { plain = true })) do
      out[#out + 1] = line
    end
  end
  out[#out + 1] = "}"

  vim.fn.writefile(out, local_path)
  cached_loaded = false
  cached_disabled_set = nil
  cached_extra_set = nil
  cached_tier = nil
  cached_source = nil
  vim.notify(
    string.format("Saved profile = %q to lua/user/local.lua. Restart Neovim to apply.", normalized),
    vim.log.levels.INFO,
    { title = "ProfileSet" }
  )
end

function M.setup_commands()
  vim.api.nvim_create_user_command("ProfileInfo", function()
    M.info()
  end, { desc = "Show active Neovim performance profile and plugin counts" })

  vim.api.nvim_create_user_command("ProfileSet", function(cmd_opts)
    M.set_local_profile(cmd_opts.args)
  end, {
    nargs = 1,
    complete = function(arg_lead)
      return vim.tbl_filter(function(item)
        return vim.startswith(item, arg_lead)
      end, VALID_TIERS)
    end,
    desc = "Write machine-local profile tier (minimum|medium|full) to lua/user/local.lua",
  })
end

return M
