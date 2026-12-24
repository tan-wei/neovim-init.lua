---@type LazyPluginSpec
local M = {
  "monaqa/dial.nvim",
  lazy = true,
}

M.config = function()
  local augend = require "dial.augend"

  local default_augends = {
    augend.integer.alias.decimal,
    augend.integer.alias.hex,
    augend.constant.new {
      elements = { "false", "true" },
      cyclic = false,
      preserve_case = true,
    },
    augend.constant.new {
      elements = { "no", "yes" },
      cyclic = false,
      preserve_case = true,
    },
    augend.constant.new {
      elements = { "off", "on" },
      cyclic = false,
      preserve_case = true,
    },
    augend.constant.alias.alpha,
    augend.constant.alias.Alpha,
    augend.semver.alias.semver,
    augend.date.alias["%Y/%m/%d"],
    augend.date.alias["%m/%d/%Y"],
    augend.date.alias["%d/%m/%Y"],
    augend.date.alias["%m/%d/%y"],
    augend.date.alias["%m/%d"],
    augend.date.alias["%Y-%m-%d"],
    augend.date.alias["%H:%M:%S"],
    augend.date.alias["%H:%M"],
    augend.constant.new {
      elements = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" },
      word = true,
      cyclic = true,
    },
    augend.constant.new {
      elements = { "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday", "Sunday" },
      word = true,
      cyclic = true,
    },
  }

  -- `augends:on_filetype` replaces the `default` group for matching filetypes
  -- rather than inheriting from it, so prepend filetype-specific augends to
  -- `default_augends` to keep integers, hex, dates, and semver working.
  local function extend_default(extra)
    local combined = {}
    vim.list_extend(combined, extra)
    vim.list_extend(combined, default_augends)
    return combined
  end

  require("dial.config").augends:register_group {
    default = default_augends,
    visual = default_augends,
  }
  require("dial.config").augends:on_filetype {
    lua = extend_default {
      augend.constant.alias.bool,
    },
    c = extend_default {
      augend.constant.alias.bool,
    },
    cpp = extend_default {
      augend.constant.alias.bool,
    },
    python = extend_default {
      augend.constant.new { elements = { "True", "False" } },
    },
    markdown = extend_default {
      augend.misc.alias.markdown_header,
    },
  }
end

return M
