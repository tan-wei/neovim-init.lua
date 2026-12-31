local luasnip = require "luasnip"
local s = luasnip.snippet
local sn = luasnip.snippet_node
local i = luasnip.insert_node
local c = luasnip.choice_node
local fmt = require("luasnip.extras.fmt").fmt

---@type any[]
local M = {
  s(
    {
      trig = "main",
      name = "Rust Main",
      dscr = "Choice-based Rust main entry point",
    },
    c(1, {
      sn(
        nil,
        fmt(
          [[
fn main() {{
    {}
}}
          ]],
          { i(1) }
        )
      ),
      sn(
        nil,
        fmt(
          [[
fn main() -> Result<(), Box<dyn std::error::Error>> {{
    {}
    Ok(())
}}
          ]],
          { i(1) }
        )
      ),
    })
  ),

  s(
    {
      trig = "fn",
      name = "Rust Function",
      dscr = "Choice-based Rust function (private / pub)",
    },
    c(1, {
      sn(
        nil,
        fmt(
          [[
fn {}({}) -> {} {{
    {}
}}
          ]],
          { i(1, "name"), i(2), i(3, "()"), i(4) }
        )
      ),
      sn(
        nil,
        fmt(
          [[
pub fn {}({}) -> {} {{
    {}
}}
          ]],
          { i(1, "name"), i(2), i(3, "()"), i(4) }
        )
      ),
    })
  ),

  s({
    trig = "der",
    name = "Rust Derive",
    dscr = "#[derive(...)] attribute",
  }, fmt("#[derive({})]", { i(1, "Debug, Clone") })),

  s(
    {
      trig = "struct",
      name = "Rust Struct",
      dscr = "Struct with #[derive(Debug, Clone)]",
    },
    fmt(
      [[
#[derive({})]
pub struct {} {{
    {}
}}
      ]],
      {
        i(1, "Debug, Clone"),
        i(2, "Name"),
        i(3, "pub field: String,"),
      }
    )
  ),

  s(
    {
      trig = "enum",
      name = "Rust Enum",
      dscr = "Enum with #[derive(Debug, Clone, PartialEq, Eq)]",
    },
    fmt(
      [[
#[derive({})]
pub enum {} {{
    {}
}}
      ]],
      {
        i(1, "Debug, Clone, PartialEq, Eq"),
        i(2, "Kind"),
        i(3, "Default,"),
      }
    )
  ),

  s(
    {
      trig = "impl",
      name = "Rust Impl",
      dscr = "Inherent impl or Trait impl block",
    },
    c(1, {
      sn(
        nil,
        fmt(
          [[
impl {} {{
    {}
}}
          ]],
          { i(1, "Type"), i(2) }
        )
      ),
      sn(
        nil,
        fmt(
          [[
impl {} for {} {{
    {}
}}
          ]],
          { i(1, "Trait"), i(2, "Type"), i(3) }
        )
      ),
    })
  ),

  s(
    {
      trig = "test",
      name = "Rust Unit Test",
      dscr = "#[test] function",
    },
    fmt(
      [[
#[test]
fn {}() {{
    {}
}}
      ]],
      { i(1, "test_case"), i(2, "assert_eq!(1, 1);") }
    )
  ),

  s(
    {
      trig = "tmod",
      name = "Rust Test Module",
      dscr = "#[cfg(test)] mod tests skeleton",
    },
    fmt(
      [[
#[cfg(test)]
mod tests {{
    use super::*;

    #[test]
    fn {}() {{
        {}
    }}
}}
      ]],
      { i(1, "it_works"), i(2, "assert!(true);") }
    )
  ),

  s(
    {
      trig = "iflet",
      name = "Rust if let",
      dscr = "if let pattern matching block",
    },
    fmt(
      [[
if let {} = {} {{
    {}
}}
      ]],
      { i(1, "Some(val)"), i(2, "expr"), i(3) }
    )
  ),

  s(
    {
      trig = "match",
      name = "Rust Match",
      dscr = "match expression skeleton",
    },
    fmt(
      [[
match {} {{
    {} => {},
    _ => {},
}}
      ]],
      { i(1, "expr"), i(2, "pattern"), i(3, "todo!()"), i(4, "todo!()") }
    )
  ),
}

return M
