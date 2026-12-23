local project_config = require "util.project_config"

local M = {}

local function escape_double_quotes(variable_name)
  return (string.gsub(variable_name, '"', '\\"'))
end

local STREAM_LOCATION = '" << __FILE__ << ":" << __LINE__ << "'

---@type table<string, string?>
local runtime_overrides = {}

---@type table<string, { order: string[], default: string, logger_field: string, handle_field: string, builders: table<string, fun(handle: string): table> }>
local LANG_CONFIG = {
  cpp = {
    default = "cout",
    logger_field = "debugprint_cpp_logger",
    handle_field = "debugprint_cpp_logger_handle",
    order = {
      "cout",
      "cerr",
      "println",
      "spdlog",
      "fmtlog",
      "quill",
      "boost_log",
      "log4cpp",
      "loguru",
      "plog",
      "glog",
    },
    builders = {
      cout = function()
        return {
          left = 'std::cout << "',
          right = '" << "\\n";',
          mid_var = '" << ',
          right_var = ' << "\\n";',
          location = STREAM_LOCATION,
          escape_variable_name = escape_double_quotes,
        }
      end,
      cerr = function()
        return {
          left = 'std::cerr << "',
          right = '" << std::endl;',
          mid_var = '" << ',
          right_var = " << std::endl;",
          location = STREAM_LOCATION,
          escape_variable_name = escape_double_quotes,
        }
      end,
      println = function()
        return {
          left = 'std::println("',
          right = '");',
          mid_var = '{}", ',
          right_var = ");",
          display_snippet = false,
          escape_variable_name = escape_double_quotes,
        }
      end,
      spdlog = function()
        return {
          left = 'spdlog::debug("',
          right = '");',
          mid_var = '{}", ',
          right_var = ");",
          display_snippet = false,
          escape_variable_name = escape_double_quotes,
        }
      end,
      fmtlog = function()
        return {
          left = 'logd("',
          right = '");',
          mid_var = '{}", ',
          right_var = ");",
          display_snippet = false,
          escape_variable_name = escape_double_quotes,
        }
      end,
      quill = function(handle)
        return {
          left = ('LOG_DEBUG(%s, "'):format(handle),
          right = '");',
          mid_var = '{}", ',
          right_var = ");",
          display_snippet = false,
          escape_variable_name = escape_double_quotes,
        }
      end,
      boost_log = function()
        return {
          left = 'BOOST_LOG_TRIVIAL(debug) << "',
          right = '";',
          mid_var = '" << ',
          right_var = ";",
          escape_variable_name = escape_double_quotes,
        }
      end,
      log4cpp = function(handle)
        return {
          left = ('%s.debugStream() << "'):format(handle),
          right = '";',
          mid_var = '" << ',
          right_var = ";",
          escape_variable_name = escape_double_quotes,
        }
      end,
      loguru = function()
        return {
          left = 'LOG_S(INFO) << "',
          right = '";',
          mid_var = '" << ',
          right_var = ";",
          escape_variable_name = escape_double_quotes,
        }
      end,
      plog = function()
        return {
          left = 'PLOGD << "',
          right = '";',
          mid_var = '" << ',
          right_var = ";",
          escape_variable_name = escape_double_quotes,
        }
      end,
      glog = function()
        return {
          left = 'LOG(INFO) << "',
          right = '";',
          mid_var = '" << ',
          right_var = ";",
          escape_variable_name = escape_double_quotes,
        }
      end,
    },
  },
  python = {
    default = "print",
    logger_field = "debugprint_python_logger",
    handle_field = "debugprint_python_logger_handle",
    order = {
      "print",
      "logging",
      "logger",
      "loguru",
      "structlog",
      "icecream",
      "rich",
      "pprint",
    },
    builders = {
      print = function()
        return {
          left = 'print("',
          left_var = 'print(f"',
          right = '")',
          mid_var = "{",
          right_var = '}")',
          escape_variable_name = escape_double_quotes,
        }
      end,
      logging = function()
        return {
          left = 'logging.debug("',
          right = '")',
          mid_var = '%s", ',
          right_var = ")",
          escape_variable_name = escape_double_quotes,
        }
      end,
      logger = function(handle)
        return {
          left = ('%s.debug("'):format(handle),
          right = '")',
          mid_var = '%s", ',
          right_var = ")",
          escape_variable_name = escape_double_quotes,
        }
      end,
      loguru = function(handle)
        return {
          left = ('%s.debug("'):format(handle),
          right = '")',
          mid_var = '{}", ',
          right_var = ")",
          display_snippet = false,
          escape_variable_name = escape_double_quotes,
        }
      end,
      structlog = function(handle)
        return {
          left = ('%s.debug("'):format(handle),
          right = '")',
          mid_var = '", value=',
          right_var = ")",
          escape_variable_name = escape_double_quotes,
        }
      end,
      icecream = function()
        return {
          left = 'ic("',
          right = '")',
          mid_var = '", ',
          right_var = ")",
          escape_variable_name = escape_double_quotes,
        }
      end,
      rich = function()
        return {
          left = 'console.log("',
          right = '")',
          mid_var = '", ',
          right_var = ")",
          escape_variable_name = escape_double_quotes,
        }
      end,
      pprint = function()
        return {
          left = 'pprint("',
          left_var = 'pprint(("',
          right = '")',
          mid_var = '", ',
          right_var = "))",
          escape_variable_name = escape_double_quotes,
        }
      end,
    },
  },
}

---@param lang string
---@return string|table
local function configured_logger(lang)
  local spec = LANG_CONFIG[lang]
  if runtime_overrides[lang] ~= nil then
    return runtime_overrides[lang]
  end

  local configured = project_config.get(spec.logger_field)
  if configured == nil or configured == "" then
    return spec.default
  end

  return configured
end

---@param lang string
---@return string
local function configured_handle(lang)
  local spec = LANG_CONFIG[lang]
  local handle = project_config.get(spec.handle_field)
  if type(handle) ~= "string" or handle == "" then
    return "logger"
  end

  return handle
end

---@param lang string
---@return table
function M.resolve(lang)
  local spec = LANG_CONFIG[lang]
  assert(spec, "Unsupported debugprint logger language: " .. tostring(lang))

  local choice = configured_logger(lang)
  if type(choice) == "table" then
    local custom = vim.deepcopy(choice)
    if custom.escape_variable_name == nil then
      custom.escape_variable_name = escape_double_quotes
    end
    return custom
  end

  local builder = spec.builders[choice]
  if not builder then
    vim.notify(
      ("Unknown debugprint %s logger %q; falling back to %q"):format(lang, tostring(choice), spec.default),
      vim.log.levels.WARN,
      { title = "debugprint.nvim" }
    )
    builder = spec.builders[spec.default]
  end

  return builder(configured_handle(lang))
end

---@return table<string, fun(): table>
function M.filetypes()
  return {
    cpp = function()
      return M.resolve "cpp"
    end,
    python = function()
      return M.resolve "python"
    end,
  }
end

---@param lang string
---@param preset? string
function M.set(lang, preset)
  local spec = LANG_CONFIG[lang]
  if not spec then
    return
  end

  if preset == nil or preset == "" then
    runtime_overrides[lang] = nil
    return
  end

  if not spec.builders[preset] then
    vim.notify(
      ("Unknown debugprint %s logger preset: %s"):format(lang, preset),
      vim.log.levels.WARN,
      { title = "debugprint.nvim" }
    )
    return
  end

  runtime_overrides[lang] = preset
end

---@param lang? string
function M.select(lang)
  local target_lang = lang or vim.bo.filetype
  local spec = LANG_CONFIG[target_lang]
  if not spec then
    vim.notify(
      ("Debug print logger presets are configured for cpp and python (current filetype: %s)"):format(
        target_lang ~= "" and target_lang or "<none>"
      ),
      vim.log.levels.INFO,
      { title = "debugprint.nvim" }
    )
    return
  end

  local project_choice = project_config.get(spec.logger_field) or spec.default
  local active = configured_logger(target_lang)
  local items = {}

  if runtime_overrides[target_lang] ~= nil then
    local project_label = type(project_choice) == "table" and "custom table" or tostring(project_choice)
    table.insert(items, {
      id = nil,
      label = ("<project default: %s>"):format(project_label),
    })
  end

  for _, name in ipairs(spec.order) do
    local suffix = {}
    if active == name then
      table.insert(suffix, "active")
    end
    if project_choice == name then
      table.insert(suffix, "project")
    end
    local tag = #suffix > 0 and (" (" .. table.concat(suffix, ", ") .. ")") or ""
    table.insert(items, {
      id = name,
      label = name .. tag,
    })
  end

  vim.ui.select(items, {
    prompt = ("Select %s debugprint logger:"):format(target_lang),
    format_item = function(item)
      return item.label
    end,
  }, function(choice)
    if not choice then
      return
    end

    M.set(target_lang, choice.id)
    local active_now = configured_logger(target_lang)
    local active_label = type(active_now) == "table" and "custom table" or tostring(active_now)
    vim.notify(
      ("debugprint %s logger set to %s"):format(target_lang, active_label),
      vim.log.levels.INFO,
      { title = "debugprint.nvim" }
    )
  end)
end

return M
