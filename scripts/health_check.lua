local M = {}

local CHECKHEALTH_TIMEOUT_MS = 90000

-- Core lazy-loaded plugins with healthchecks that should be verified whenever
-- enabled as a spec under the current profile tier (in addition to startup/VeryLazy plugins).
local CORE_HEALTH_PLUGINS = {
  { name = "blink.cmp", dir = "cmp", stem = "blink-cmp" },
  { name = "LuaSnip", dir = "snippet", stem = "LuaSnip" },
  { name = "nvim-lspconfig", dir = "lsp", stem = "nvim-lspconfig" },
  { name = "nvim-treesitter", dir = "treesitter", stem = "nvim-treesitter" },
  { name = "mason.nvim", dir = "lsp", stem = "mason" },
  { name = "conform.nvim", dir = "formatter", stem = "conform" },
  { name = "overseer.nvim", dir = "code-runner", stem = "overseer" },
  { name = "nvim-dap", dir = "dap", stem = "nvim-dap" },
  { name = "noice.nvim", dir = "ui", stem = "noice" },
  { name = "grug-far.nvim", dir = "search", stem = "grug-far" },
}

---@param pattern string
---@param opts? { local_only?: boolean, tiers?: string[] }
local function regex(pattern, opts)
  return vim.tbl_extend("force", opts or {}, {
    kind = "regex",
    value = pattern,
  })
end

---@param text string
---@param opts? { local_only?: boolean, tiers?: string[] }
local function literal(text, opts)
  return vim.tbl_extend("force", opts or {}, {
    kind = "literal",
    value = text,
  })
end

-- Keep rules narrow, section-scoped, and justified.
-- Entries marked `local_only = true` are NOT applied when `vim.env.CI` is set,
-- so CI never masks issues that shouldn't exist in a clean CI runner.
-- Entries with `tiers = { ... }` only apply under those profile tiers.
local ignored_rules_by_section = {
  ["blink-cmp-git"] = {
    literal [["glab" not found, will use "curl" instead.]],
  },
  ["blink.cmp"] = {
    literal [[Some providers may show up as "disabled" but are enabled dynamically]],
  },
  lazy = {
    regex([[^found existing packages at]], { local_only = true }),
  },
  mason = {
    -- Optional ecosystems pre-installed on GitHub Ubuntu runners, but often absent locally.
    regex([[^\(\(Composer\|PHP\|java\|javac\|julia\): not available\)$]], { local_only = true }),
  },
  overseer = {
    -- Built-in template providers report warnings when the cwd lacks their project files/CLIs.
    regex [[^{[a-zA-Z0-9_-]\+}: \(No .* found\|Command ".*" not found\|executable .* not found\)$]],
  },
  snacks = {
    literal [[dashboard did not open: `headless`]],
    -- Disabled snacks modules still emit `setup {disabled}` / `is not ready` and
    -- run optional `snacks.image` tool probes.
    literal [[setup {disabled}]],
    literal [[is not ready]],
    literal [[your terminal does not support the kitty graphics protocol]],
    literal [[Image rendering in docs with missing treesitter parsers won't work]],
    regex [[^Missing Treesitter languages:]],
    literal [[Tool not found: 'mmdc']],
    literal [[`mmdc` is required to render Mermaid diagrams]],
    literal [[None of the tools found: 'kitty', 'wezterm', 'ghostty']],
    literal [[None of the tools found: 'tectonic', 'pdflatex']],
    literal [[`tectonic` or `pdflatex` is required to render LaTeX math expressions]],
    -- Minimum tier skips installing imagemagick (which pulls in gs) and lazygit in CI.
    literal([[Tool not found: 'gs']], { tiers = { "minimum" } }),
    literal([[`gs` is required to render PDF files]], { tiers = { "minimum" } }),
    literal([[None of the tools found: 'magick', 'convert']], { tiers = { "minimum" } }),
    literal([[`magick` is required to convert images.]], { tiers = { "minimum" } }),
    literal([[{lazygit} not installed]], { tiers = { "minimum" } }),
  },
  ["vim.deprecated"] = {
    -- Upstream plugins not yet migrated to Nvim 0.14+ APIs.
    literal [[vim.F.if_nil is deprecated. Feature will be removed in Nvim 0.15]],
    literal [[vim.validate{<table>} is deprecated. Feature will be removed in Nvim 1.0]],
  },
  ["vim.health"] = {
    literal [[Graphics protocol: not supported by this terminal.]],
    regex [[^command failed:.*"infocmp", "-L" ]],
    literal([[Build is outdated.]], { local_only = true }),
  },
  ["vim.lsp"] = {
    -- Composite filetypes shipped by upstream nvim-lspconfig server definitions.
    regex [[^Unknown filetype '\(gotmpl\|markdown\.mdx\|yaml\.\(docker-compose\|gitlab\|helm-values\)\)' ]],
    regex([[^Log size:.*KB$]], { local_only = true }),
  },
  ["vim.pack"] = {
    literal([[Lockfile is absent, plugin directory is present.]], { local_only = true }),
  },
  ["vim.provider"] = {
    -- Headless Linux CI has no X11/Wayland DISPLAY for xclip.
    literal [[No clipboard tool found. Clipboard registers]],
  },
  vimtex = {
    -- Full TeXLive is intentionally not installed on CI runners.
    literal [[|g:vimtex_compiler_method| (`latexmk`) is not executable!]],
    literal [[biber is not executable!]],
    literal [[bibtex is not executable!]],
    literal([[Skim is not installed]], { local_only = true }),
  },
}

local function current_tier()
  local ok, profile = pcall(require, "user.profile")
  if ok and type(profile.current) == "function" then
    return profile.current()
  end
  return "full"
end

local function rule_applies(rule, is_ci, tier)
  if is_ci and rule.local_only then
    return false
  end
  if rule.tiers and not vim.tbl_contains(rule.tiers, tier) then
    return false
  end
  return true
end

local function compile_rules(is_ci, tier)
  local compiled = {}
  for section, rules in pairs(ignored_rules_by_section) do
    local list = {}
    for _, rule in ipairs(rules) do
      if rule_applies(rule, is_ci, tier) then
        table.insert(list, {
          kind = rule.kind,
          raw = rule.value,
          matcher = rule.kind == "regex" and vim.regex(rule.value) or rule.value,
          hits = 0,
        })
      end
    end
    if #list > 0 then
      compiled[section] = list
    end
  end
  return compiled
end

local function gh_group_open(title)
  if vim.env.CI then
    print(string.format("::group::%s", title))
  end
end

local function gh_group_close()
  if vim.env.CI then
    print "::endgroup::"
  end
end

local function gh_error(message)
  if vim.env.CI then
    print(string.format("::error::%s", message))
  end
end

local function gh_notice(message)
  if vim.env.CI then
    print(string.format("::notice::%s", message))
  end
end

local function fail_check(message)
  gh_error(message)
  vim.api.nvim_echo({ { message, "ErrorMsg" } }, true, {})
  vim.cmd "cquit 1"
end

local function prepare_plugins_for_health()
  -- Trigger UIEnter + VeryLazy so UI-gated plugins (snacks.dashboard/input/picker,
  -- noice, etc.) initialize as they do in an interactive session.
  pcall(vim.api.nvim_exec_autocmds, "UIEnter", {})
  pcall(vim.api.nvim_exec_autocmds, "User", { pattern = "VeryLazy" })

  local ok_cfg, lazy_cfg = pcall(require, "lazy.core.config")
  if not ok_cfg or not lazy_cfg or not lazy_cfg.plugins then
    return
  end

  local profile = require "user.profile"
  local to_load = {}
  for _, entry in ipairs(CORE_HEALTH_PLUGINS) do
    if profile.spec_enabled(entry.dir, entry.stem) and lazy_cfg.plugins[entry.name] then
      to_load[#to_load + 1] = entry.name
    end
  end

  if #to_load > 0 then
    require("lazy").load { plugins = to_load }
  end
end

local function health_buffer_lines()
  vim.cmd "silent checkhealth"

  local target
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_get_name(bufnr) == "health://" then
      target = bufnr
      break
    end
  end

  if not target then
    fail_check "Health check failed: could not find health:// buffer"
    return nil
  end

  -- Neovim 0.12+ runs `:checkhealth` asynchronously via `vim.async` and marks
  -- the `health://` buffer non-modifiable once every healthcheck completes.
  local completed = vim.wait(CHECKHEALTH_TIMEOUT_MS, function()
    return not vim.api.nvim_buf_is_valid(target) or not vim.bo[target].modifiable
  end, 100)

  if not completed then
    fail_check(
      string.format("Health check failed: timed out after %dms waiting for :checkhealth", CHECKHEALTH_TIMEOUT_MS)
    )
    return nil
  end

  if not vim.api.nvim_buf_is_valid(target) then
    fail_check "Health check failed: health:// buffer became invalid before completion"
    return nil
  end

  return vim.api.nvim_buf_get_lines(target, 0, -1, false)
end

local function parse_findings(lines)
  local findings = {}
  local sections_seen = {}
  local section

  for _, line in ipairs(lines) do
    -- Top-level health section headers look like `vim.lsp:  1 ⚠️` (never end with `~`).
    local next_section = not line:match "~%s*$" and line:match "^([%w%._%-]+):%s"
    if next_section then
      section = next_section
      sections_seen[section] = true
    else
      -- Strictly match `vim.health` warning/error list items (optional icon, no OK text).
      local message = line:match "^%s*%- [^%w]*WARNING%s+(.*)$"
      if message then
        table.insert(findings, {
          section = section or "<unknown>",
          severity = "warning",
          message = message,
        })
      else
        message = line:match "^%s*%- [^%w]*ERROR%s+(.*)$"
        if message then
          table.insert(findings, {
            section = section or "<unknown>",
            severity = "error",
            message = message,
          })
        end
      end
    end
  end

  return findings, sections_seen
end

local function is_ignored(finding, compiled_rules)
  local rules = compiled_rules[finding.section]
  if not rules then
    return false
  end

  for _, rule in ipairs(rules) do
    if rule.kind == "literal" and string.find(finding.message, rule.matcher, 1, true) then
      rule.hits = rule.hits + 1
      return true
    end

    if rule.kind == "regex" and rule.matcher:match_str(finding.message) then
      rule.hits = rule.hits + 1
      return true
    end
  end

  return false
end

local function sort_findings(findings)
  table.sort(findings, function(left, right)
    if left.section == right.section then
      if left.severity == right.severity then
        return left.message < right.message
      end

      return left.severity < right.severity
    end

    return left.section < right.section
  end)
end

local function summarize_by_section(findings)
  local counts = {}

  for _, finding in ipairs(findings) do
    counts[finding.section] = (counts[finding.section] or 0) + 1
  end

  local sections = vim.tbl_keys(counts)
  table.sort(sections)

  return sections, counts
end

local function collect_unused_rules(compiled_rules, sections_seen)
  local unused = {}
  local sections = vim.tbl_keys(compiled_rules)
  table.sort(sections)
  for _, section in ipairs(sections) do
    if sections_seen[section] then
      for _, rule in ipairs(compiled_rules[section]) do
        if rule.hits == 0 then
          table.insert(unused, { section = section, raw = rule.raw })
        end
      end
    end
  end
  return unused
end

function M.check()
  local is_ci = vim.env.CI ~= nil and vim.env.CI ~= ""
  local tier = current_tier()
  local compiled_rules = compile_rules(is_ci, tier)

  prepare_plugins_for_health()

  local lines = health_buffer_lines()
  if not lines then
    return
  end

  local findings, sections_seen = parse_findings(lines)
  local section_count = vim.tbl_count(sections_seen)
  if section_count == 0 then
    fail_check "Health check failed: parsed 0 sections from health:// buffer"
    return
  end

  local actionable = {}
  local ignored = {}

  for _, finding in ipairs(findings) do
    if is_ignored(finding, compiled_rules) then
      ignored[#ignored + 1] = finding
    else
      actionable[#actionable + 1] = finding
    end
  end

  sort_findings(actionable)
  sort_findings(ignored)

  print(
    string.format(
      "Health findings (tier=%s, sections=%d): total %d  ignored %d  actionable %d",
      tier,
      section_count,
      #findings,
      #ignored,
      #actionable
    )
  )

  gh_group_open "Ignored health findings by section"
  if #ignored > 0 then
    local sections, counts = summarize_by_section(ignored)
    for _, section in ipairs(sections) do
      print(string.format("~ %s: %d", section, counts[section]))
    end
  else
    print "  (none)"
  end
  gh_group_close()

  if is_ci and tier == "full" then
    local unused = collect_unused_rules(compiled_rules, sections_seen)
    if #unused > 0 then
      gh_group_open "Unused ignore rules (check if obsolete)"
      for _, entry in ipairs(unused) do
        print(string.format("? [%s] %s", entry.section, entry.raw))
      end
      gh_group_close()
    end
  end

  if #actionable == 0 then
    gh_notice "Health check passed: no non-ignored WARNING/ERROR findings remained."
    print "Health check passed: no non-ignored WARNING/ERROR findings remained."
    return
  end

  gh_group_open "Actionable health findings"
  for _, finding in ipairs(actionable) do
    local marker = finding.severity == "error" and "×" or "!"
    print(string.format("%s [%s] %s", marker, finding.section, finding.message))
  end
  gh_group_close()

  fail_check(string.format("Health check failed: %d actionable finding(s)", #actionable))
end

return M
