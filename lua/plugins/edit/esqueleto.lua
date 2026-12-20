---@type LazyPluginSpec
local M = {
  "cvigilv/esqueleto.nvim",
  cmd = { "EsqueletoInsert", "EsqueletoNew", "Template" },
}

-- Map file extensions directly to template groups so extensions that share a
-- Neovim filetype (e.g. .hpp and .cpp both have ft=cpp) resolve automatically
-- when unambiguous, while still popping up vim.ui.select if a group has
-- multiple templates or if no specific group matches.
local extension_pattern_map = {
  h = "c_header",
  c = "c_source",
  hpp = "cpp_header",
  hh = "cpp_header",
  hxx = "cpp_header",
  cpp = "cpp_source",
  cc = "cpp_source",
  cxx = "cpp_source",
  ["c++"] = "cpp_source",
}

local function list_pattern_dirs(directories)
  local dirs = type(directories) == "table" and directories or { directories }
  local patterns = {}
  local seen = {}

  for _, dir in ipairs(dirs) do
    if vim.fn.isdirectory(dir) == 1 then
      for name, entry_type in vim.fs.dir(dir) do
        if entry_type == "directory" and not seen[name] then
          seen[name] = true
          table.insert(patterns, name)
        end
      end
    end
  end

  table.sort(patterns)
  return patterns
end

local function collect_all_templates(core, patterns, opts)
  local all_templates = {}
  for _, pattern in ipairs(patterns) do
    local templates = core.gettemplates(pattern, opts)
    for name, filepath in pairs(templates) do
      all_templates[pattern .. "/" .. name] = filepath
    end
  end
  return all_templates
end

local function resolve_pattern(patterns)
  local filename = vim.fn.expand "%:t"
  if filename ~= "" and vim.tbl_contains(patterns, filename) then
    return filename
  end

  local ext = vim.fn.expand("%:e"):lower()
  local mapped = ext ~= "" and extension_pattern_map[ext] or nil
  if mapped and vim.tbl_contains(patterns, mapped) then
    return mapped
  end

  local filetype = vim.bo.filetype
  if filetype ~= "" and vim.tbl_contains(patterns, filetype) then
    return filetype
  end

  return nil
end

M.opts = {
  autouse = true,
  directories = { vim.fn.stdpath "config" .. "/templates/esqueleto" },
  patterns = function(dir)
    return list_pattern_dirs(dir)
  end,
  wildcards = {
    expand = true,
    lookup = {
      header_guard = function()
        return require("util.header_guard").build_header_guard()
      end,
      header_name = function()
        return require("util.header_guard").resolve_matching_header()
      end,
      author = function()
        return require("util.project_config").get "header_field_author" or ""
      end,
      email = function()
        return require("util.project_config").get "header_field_author_email" or ""
      end,
      project = function()
        return require("util.project_config").get "header_field_project" or ""
      end,
    },
  },
  advanced = {
    -- Manual trigger only (via :EsqueletoInsert / :Template); disable BufNewFile auto-insertion.
    ignored_patterns = { ".*" },
    ignore_os_files = true,
  },
}

M.config = function(_, opts)
  local esqueleto = require "esqueleto"
  local config = require "esqueleto.config"
  local core = require "esqueleto.core"

  esqueleto.setup(opts)
  local resolved_opts = config.update_config(opts)

  local function insert_template(force_choose)
    local patterns = list_pattern_dirs(resolved_opts.directories)
    local matched_pattern = not force_choose and resolve_pattern(patterns) or nil

    if matched_pattern then
      local templates = core.gettemplates(matched_pattern, resolved_opts)
      if not vim.tbl_isempty(templates) then
        core.selecttemplate(templates, resolved_opts)
        return
      end
    end

    local all_templates = collect_all_templates(core, patterns, resolved_opts)
    if vim.tbl_isempty(all_templates) then
      vim.notify("esqueleto: no templates found", vim.log.levels.WARN)
      return
    end

    local picker_opts = vim.tbl_extend("force", resolved_opts, { autouse = false })
    core.selecttemplate(all_templates, picker_opts)
  end

  vim.api.nvim_create_user_command("EsqueletoInsert", function(cmd_opts)
    insert_template(cmd_opts.bang)
  end, { bang = true, desc = "Insert file template (use ! to pick from all templates)" })

  vim.api.nvim_create_user_command("Template", function(cmd_opts)
    insert_template(cmd_opts.bang)
  end, { bang = true, desc = "Insert file template (alias for :EsqueletoInsert)" })
end

return M
