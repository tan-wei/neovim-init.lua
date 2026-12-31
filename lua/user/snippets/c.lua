local luasnip = require "luasnip"
local s = luasnip.snippet
local sn = luasnip.snippet_node
local t = luasnip.text_node
local i = luasnip.insert_node
local f = luasnip.function_node
local c = luasnip.choice_node
local d = luasnip.dynamic_node
local fmt = require("luasnip.extras.fmt").fmt
local events = require "luasnip.util.events"

local header_guard = require "util.header_guard"

local function build_header_guard()
  return header_guard.build_header_guard()
end

local function matching_header_name()
  return header_guard.resolve_matching_header()
end

local function collect_sibling_headers()
  local current_dir = vim.fn.expand "%:p:h"
  if current_dir == "" or vim.fn.isdirectory(current_dir) ~= 1 then
    return {}
  end

  local current_file = vim.fn.expand "%:t"
  local headers = {}

  for name, entry_type in vim.fs.dir(current_dir) do
    if entry_type == "file" and name ~= current_file and vim.fn.fnamemodify(name, ":e"):lower() == "h" then
      table.insert(headers, name)
    end
  end

  table.sort(headers)
  return headers
end

local function include_choice_node()
  local choices = {}
  local seen = {}

  local function add_text_choice(text)
    if text ~= nil and text ~= "" and not seen[text] then
      seen[text] = true
      table.insert(choices, t(text))
    end
  end

  local extension = vim.fn.expand("%:e"):lower()
  local stem = vim.fn.expand "%:t:r"
  local matched = matching_header_name()

  if extension == "c" and stem ~= "" and stem ~= "main" then
    add_text_choice(string.format('#include "%s"', matched))
  end

  for _, header in ipairs(collect_sibling_headers()) do
    add_text_choice(string.format('#include "%s"', header))
  end

  table.insert(choices, sn(nil, fmt('#include "{}"', { i(1, matched) })))
  table.insert(choices, sn(nil, fmt("#include <{}>", { i(1, "stdio.h") })))

  for _, system_header in ipairs {
    "assert.h",
    "errno.h",
    "inttypes.h",
    "limits.h",
    "stdbool.h",
    "stddef.h",
    "stdint.h",
    "stdio.h",
    "stdlib.h",
    "string.h",
  } do
    add_text_choice(string.format("#include <%s>", system_header))
  end

  return sn(nil, { c(1, choices) })
end

local function repeated_name(default_name)
  return function(args)
    local name = args[1][1]
    if name == nil or name == "" then
      return default_name
    end
    return name
  end
end

local function add_header_callback()
  return {
    callbacks = {
      [-1] = {
        [events.enter] = function(snip)
          if snip._header_added then
            return
          end

          snip._header_added = true

          vim.schedule(function()
            pcall(vim.cmd, "silent! AddHeader")
          end)
        end,
      },
    },
  }
end

---@type any[]
local M = {
  s({
    trig = "inc",
    name = "C Include",
    dscr = "Choice-based C #include with companion and sibling headers",
  }, d(1, include_choice_node, {})),

  s(
    {
      trig = "hf",
      name = "C Header File",
      dscr = "C header file with AddHeader and computed include guard",
    },
    fmt(
      [[
#ifndef {}
#define {}

{}

#endif /* !{} */
      ]],
      {
        f(build_header_guard),
        f(build_header_guard),
        i(1),
        f(build_header_guard),
      }
    ),
    add_header_callback()
  ),

  s(
    {
      trig = "hguard",
      name = "C Header Guard",
      dscr = "Include guard using project header guard naming",
    },
    fmt(
      [[
#ifndef {}
#define {}

{}

#endif /* !{} */
      ]],
      {
        f(build_header_guard),
        f(build_header_guard),
        i(1),
        f(build_header_guard),
      }
    )
  ),

  s(
    {
      trig = "cf",
      name = "C Source File",
      dscr = "C source file with AddHeader and matching header include",
    },
    fmt(
      [[
#include "{}"

{}
      ]],
      {
        f(matching_header_name),
        i(1),
      }
    ),
    add_header_callback()
  ),

  s(
    {
      trig = "main",
      name = "C Main",
      dscr = "Choice-based C main entry point",
    },
    c(1, {
      sn(
        nil,
        fmt(
          [[
int main(int argc, char *argv[]) {{
  (void)argc;
  (void)argv;
  {}
  return 0;
}}
          ]],
          { i(1) }
        )
      ),
      sn(
        nil,
        fmt(
          [[
int main(void) {{
  {}
  return 0;
}}
          ]],
          { i(1) }
        )
      ),
    })
  ),

  s(
    {
      trig = "struct",
      name = "C Typedef Struct",
      dscr = "Named typedef struct declaration",
    },
    fmt(
      [[
typedef struct {} {{
  {}
}} {};
      ]],
      {
        i(1, "Name"),
        i(2, "int value;"),
        f(repeated_name "Name", { 1 }),
      }
    )
  ),

  s(
    {
      trig = "enum",
      name = "C Typedef Enum",
      dscr = "Named typedef enum declaration",
    },
    fmt(
      [[
typedef enum {} {{
  {}
}} {};
      ]],
      {
        i(1, "Kind"),
        i(2, "KIND_NONE = 0,"),
        f(repeated_name "Kind", { 1 }),
      }
    )
  ),

  s(
    {
      trig = "externc",
      name = "C++ Extern C Guard",
      dscr = 'Wrap declarations in #ifdef __cplusplus extern "C"',
    },
    fmt(
      [[
#ifdef __cplusplus
extern "C" {{
#endif

{}

#ifdef __cplusplus
}}
#endif
      ]],
      { i(1) }
    )
  ),
}

return M
