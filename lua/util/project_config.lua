local M = {}

local sections = {
  {
    title = "Project metadata",
    fields = {
      { name = "header_field_project", default = "TODO: Project Name", template = "TODO: Project Name" },
      { name = "templates_guard_prefix", template = "TODO: Template Guard Prefix" },
      { name = "header_field_author", default = "Winterreise", template = "TODO: Author Name" },
      { name = "header_field_author_email", default = "winterreise.tanwei@gmail.com", template = "TODO: Author Email" },
      { name = "header_auto_add_header", default = 0 },
      { name = "header_auto_update_header", default = 1 },
      { name = "header_field_filename", default = 1 },
      { name = "header_field_timestamp", default = 1 },
      { name = "header_field_timestamp_format", default = "%Y-%m-%d %H:%M:%S" },
      { name = "header_field_modified_by", default = 1 },
      { name = "header_alignment", default = 1 },
    },
  },
  {
    title = "Editor behavior",
    fields = {
      { name = "disable_autoformat", default = false },
      { name = "restore_overseer_tasks", default = false },
    },
  },
  {
    title = "ClassLayout",
    fields = {
      -- Extra compiler flags appended to every classlayout.nvim invocation.
      -- Needed because the plugin drops target/architecture flags (e.g. -msse4),
      -- which makes clang abort early and report "no layout found".
      { name = "classlayout_extra_flags", default = {} },
    },
  },
  {
    title = "Godbolt",
    fields = {
      -- Compiler Explorer instance URL (override for a self-hosted instance).
      { name = "godbolt_url", default = "https://godbolt.org" },
      -- Default Compiler Explorer compiler IDs and pre-filled CLI flags per language.
      -- Run :GodboltCompiler or check https://godbolt.org/api/compilers for valid IDs.
      { name = "godbolt_cpp_compiler", default = "clang_trunk" },
      { name = "godbolt_cpp_flags", default = "" },
      { name = "godbolt_c_compiler", default = "cclang_trunk" },
      { name = "godbolt_c_flags", default = "" },
      { name = "godbolt_rust_compiler", default = "nightly" },
      { name = "godbolt_rust_flags", default = "" },
    },
  },
  {
    title = "Testing",
    fields = {
      -- Incrementally build the matching CMake target before running CTest in neotest-ctest.
      { name = "neotest_ctest_auto_build", default = true },
    },
  },
  {
    title = "Debug print",
    fields = {
      -- C++ logger preset ("cout", "cerr", "println", "spdlog", "fmtlog", "quill",
      -- "boost_log", "log4cpp", "loguru", "plog", "glog") or a custom debugprint table.
      { name = "debugprint_cpp_logger", default = "cout" },
      -- Logger handle/expression used by handle-based C++ loggers (quill, log4cpp).
      { name = "debugprint_cpp_logger_handle", default = "logger" },
      -- Python logger preset ("print", "logging", "logger", "loguru", "structlog",
      -- "icecream", "rich", "pprint") or a custom debugprint table.
      { name = "debugprint_python_logger", default = "print" },
      -- Logger handle/expression used by handle-based Python loggers (logger, loguru, structlog).
      { name = "debugprint_python_logger_handle", default = "logger" },
    },
  },
  {
    title = "Linters",
    fields = {
      {
        name = "linters",
        default = {
          actionlint = true,
          clangtidy = false,
          cmakelint = true,
          commitlint = true,
          cppcheck = false,
          cpplint = false,
          dotenv_linter = true,
          golangcilint = true,
          hadolint = true,
          markdownlint_cli2 = true,
          rubocop = true,
          yamllint = true,
        },
      },
    },
  },
  {
    title = "LaTeX",
    fields = {
      -- Empty string auto-selects by platform (Skim on macOS, Zathura on Linux,
      -- SumatraPDF on Windows/WSL with WSLg Zathura fallback).
      { name = "vimtex_view_method", default = "" },
      -- Default latexmk engine for mixed EN/CJK TeX Live documents ("-xelatex", "-lualatex", "-pdf").
      { name = "vimtex_compiler_engine", default = "-xelatex" },
      -- Keep auxiliary and output build artifacts out of the source root ("" to write in place).
      { name = "vimtex_out_dir", default = "build" },
    },
  },
  {
    title = "Markdown",
    fields = {
      { name = "bullets_enabled_file_types", default = { "markdown" } },
      { name = "bullets_line_spacing", default = 1 },
      { name = "bullets_pad_right", default = 0 },
      { name = "bullets_checkbox_partials_toggle", default = 1 },
      { name = "bullets_checkbox_markers", default = " .oOX" },
      { name = "bullets_delete_last_bullet_if_empty", default = 1 },
      { name = "bullets_auto_indent_after_colon", default = 1 },
      { name = "bullets_outline_levels", default = { "std-", "std*", "std+" } },
      { name = "vmt_auto_update_on_save", default = 1 },
      { name = "vmt_dont_insert_fence", default = 0 },
      { name = "vmt_cycle_list_item_markers", default = 1 },
      { name = "vmt_list_item_chars", default = { "*", "-", "+" } },
      { name = "table_mode_corner", default = "|" },
    },
  },
}

local fields_by_name

local function get_fields_by_name()
  if fields_by_name then
    return fields_by_name
  end

  fields_by_name = {}
  for _, section in ipairs(sections) do
    for _, field in ipairs(section.fields) do
      fields_by_name[field.name] = field
    end
  end

  return fields_by_name
end

local function copy_value(value)
  if type(value) == "table" then
    return vim.deepcopy(value)
  end

  return value
end

local function format_lua_value(value)
  if type(value) == "string" then
    return string.format("%q", value)
  end

  if type(value) == "table" then
    local items = vim.tbl_map(format_lua_value, value)
    return "{ " .. table.concat(items, ", ") .. " }"
  end

  return tostring(value)
end

local function is_list(value)
  local index = 0

  for key in pairs(value) do
    if type(key) ~= "number" then
      return false
    end
    index = math.max(index, key)
  end

  for item = 1, index do
    if value[item] == nil then
      return false
    end
  end

  return true
end

local function render_field(name, value)
  if type(value) ~= "table" or is_list(value) then
    return { "vim.g." .. name .. " = " .. format_lua_value(value) }
  end

  local lines = { "vim.g." .. name .. " = {" }
  local keys = vim.tbl_keys(value)
  table.sort(keys)

  for _, key in ipairs(keys) do
    table.insert(lines, "  " .. key .. " = " .. format_lua_value(value[key]) .. ",")
  end

  table.insert(lines, "}")
  return lines
end

function M.field(name)
  return get_fields_by_name()[name]
end

function M.sections()
  return sections
end

function M.default(name)
  local field = M.field(name)
  if not field then
    return nil
  end

  return copy_value(field.default)
end

function M.get(name)
  local value = vim.g[name]
  if value ~= nil then
    return value
  end

  return M.default(name)
end

---Reset all project-local `vim.g.*` fields back to their baseline defaults so
---settings from one repository never leak after `:cd` into another directory.
function M.reset_all()
  local ok_user_config, user_config = pcall(require, "user.config")

  for _, section in ipairs(sections) do
    for _, field in ipairs(section.fields) do
      if field.name == "linters" then
        vim.g.linters = nil
      elseif
        field.name == "restore_overseer_tasks"
        and ok_user_config
        and user_config.restore_overseer_tasks ~= nil
      then
        vim.g.restore_overseer_tasks = user_config.restore_overseer_tasks
      elseif field.default ~= nil then
        vim.g[field.name] = copy_value(field.default)
      else
        vim.g[field.name] = nil
      end
    end
  end
end

function M.render_template()
  local lines = {
    "-- Project-local Neovim config.",
    "-- This file is loaded by nvim-config-local after you trust it with :ConfigLocalTrust.",
    "-- Fill TODO fields for this repository. Other values below match the repo defaults.",
    "",
  }

  for _, section in ipairs(sections) do
    table.insert(lines, "-- " .. section.title)
    for _, field in ipairs(section.fields) do
      if field.template_lines then
        vim.list_extend(lines, field.template_lines)
      else
        local value = field.template
        if value == nil then
          value = field.default
        end
        vim.list_extend(lines, render_field(field.name, value))
      end
    end
    table.insert(lines, "")
  end

  return table.concat(lines, "\n")
end

return M
