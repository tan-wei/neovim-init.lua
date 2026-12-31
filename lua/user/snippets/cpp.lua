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

local function is_source_extension(extension)
  return extension == "cpp" or extension == "cc" or extension == "cxx" or extension == "c++"
end

local cpp_header_extensions = {
  hpp = true,
  h = true,
  hh = true,
  hxx = true,
}

--- Collect immediate sibling C/C++ headers in the current buffer's directory
--- without a recursive `globpath("**/*")` scan (which stalls large repos).
local function collect_sibling_headers()
  local current_dir = vim.fn.expand "%:p:h"
  if current_dir == "" or vim.fn.isdirectory(current_dir) ~= 1 then
    return {}
  end

  local current_file = vim.fn.expand "%:t"
  local headers = {}

  for name, entry_type in vim.fs.dir(current_dir) do
    if entry_type == "file" and name ~= current_file then
      local ext = vim.fn.fnamemodify(name, ":e"):lower()
      if cpp_header_extensions[ext] then
        table.insert(headers, name)
      end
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

  if is_source_extension(extension) and stem ~= "" and stem ~= "main" then
    -- Put the resolved matching header (same dir or sibling `include/` tree) first.
    add_text_choice(string.format('#include "%s"', matched))
  end

  for _, header in ipairs(collect_sibling_headers()) do
    add_text_choice(string.format('#include "%s"', header))
  end

  table.insert(choices, sn(nil, fmt('#include "{}"', { i(1, matched) })))
  table.insert(choices, sn(nil, fmt("#include <{}>", { i(1, "vector") })))

  for _, system_header in ipairs {
    "algorithm",
    "array",
    "cassert",
    "cstddef",
    "cstdint",
    "functional",
    "iostream",
    "memory",
    "optional",
    "span",
    "string",
    "string_view",
    "unordered_map",
    "utility",
    "vector",
  } do
    add_text_choice(string.format("#include <%s>", system_header))
  end

  return sn(nil, { c(1, choices) })
end

local function enclosing_class_name()
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = 0 })
  while ok and node do
    local node_type = node:type()
    if node_type == "class_specifier" or node_type == "struct_specifier" or node_type == "union_specifier" then
      local name_node = node:field("name")[1]
      if name_node then
        local name = vim.trim(vim.treesitter.get_node_text(name_node, 0) or "")
        if name ~= "" then
          return name
        end
      end
    end
    node = node:parent()
  end

  return "ClassName"
end

local function repeated_class_name(args)
  local name = args[1][1]
  if name == nil or name == "" then
    return "ClassName"
  end

  return name
end

local function special_members_defaulted()
  return sn(
    nil,
    fmt(
      [[
{}() = default;
~{}() = default;
      ]],
      {
        i(1, enclosing_class_name()),
        f(repeated_class_name, { 1 }),
      }
    )
  )
end

local function special_members_rule_of_three()
  return sn(
    nil,
    fmt(
      [[
{}();
~{}();
{}(const {}& other);
{}& operator=(const {}& other);
      ]],
      {
        i(1, enclosing_class_name()),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
      }
    )
  )
end

local function special_members_rule_of_five()
  return sn(
    nil,
    fmt(
      [[
{}();
~{}();
{}(const {}& other);
{}& operator=(const {}& other);
{}({}&& other) noexcept;
{}& operator=({}&& other) noexcept;
      ]],
      {
        i(1, enclosing_class_name()),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
      }
    )
  )
end

local function special_members_noncopyable()
  return sn(
    nil,
    fmt(
      [[
{}() = default;
~{}() = default;
{}(const {}& other) = delete;
{}& operator=(const {}& other) = delete;
{}({}&& other) = delete;
{}& operator=({}&& other) = delete;
      ]],
      {
        i(1, enclosing_class_name()),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
      }
    )
  )
end

local function special_members_choice_node()
  return sn(nil, {
    c(1, {
      special_members_defaulted(),
      special_members_rule_of_three(),
      special_members_rule_of_five(),
      special_members_noncopyable(),
    }),
  })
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

  s(
    {
      trig = "clsd",
      name = "C++ Class Declaration",
      dscr = "Class declaration with default ctor and dtor",
    },
    fmt(
      [[
class {} {{
 public:
  {}() = default;
  ~{}() = default;

  {}

 private:
  {}
}};
      ]],
      {
        i(1, "ClassName"),
        f(repeated_class_name, { 1 }),
        f(repeated_class_name, { 1 }),
        i(2, "// public interface"),
        i(3, "// data members"),
      }
    )
  ),

  s({
    trig = "inc",
    name = "C++ Include",
    dscr = "Choice-based include with companion and local headers",
  }, d(1, include_choice_node, {})),

  s({
    trig = "smf",
    name = "Special Member Functions",
    dscr = "Choice-based Rule of 0/3/5 special member declarations",
  }, d(1, special_members_choice_node, {})),

  s({
    trig = "rule3",
    name = "Rule of 3",
    dscr = "Destructor, copy constructor, and copy assignment operator",
  }, d(1, special_members_rule_of_three, {})),

  s({
    trig = "rule5",
    name = "Rule of 5",
    dscr = "Destructor, copy/move constructors, and copy/move assignment operators",
  }, d(1, special_members_rule_of_five, {})),

  s(
    {
      trig = "hppf",
      name = "C++ Header File",
      dscr = "Header file with AddHeader and computed guard",
    },
    fmt(
      [[
#pragma once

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
      name = "Header Guard",
      dscr = "Guard block using project header guard naming",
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
      trig = "cppf",
      name = "C++ Source File",
      dscr = "Source file with AddHeader and matching header include",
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
}

return M
