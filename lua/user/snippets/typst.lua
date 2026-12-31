local luasnip = require "luasnip"
local s = luasnip.snippet
local i = luasnip.insert_node
local fmt = require("luasnip.extras.fmt").fmt

--- Return true when the cursor is NOT inside a Typst math/formula AST node so
--- `mk` / `dm` do not nest `$...$` inside an existing equation.
local function not_in_mathzone()
  local ok, node = pcall(vim.treesitter.get_node, { bufnr = 0 })
  while ok and node do
    local node_type = node:type()
    if node_type == "math" or node_type == "formula" then
      return false
    end
    node = node:parent()
  end
  return true
end

---@type any[]
local M = {
  s(
    {
      trig = "mk",
      name = "Inline Math",
      dscr = "Typst inline math ($...$)",
    },
    fmt("${}$", { i(1) }),
    {
      condition = not_in_mathzone,
      show_condition = not_in_mathzone,
    }
  ),

  s(
    {
      trig = "dm",
      name = "Display Math",
      dscr = "Typst display math ($ ... $)",
    },
    fmt(
      [[
$
  {}
$
      ]],
      { i(1) }
    ),
    {
      condition = not_in_mathzone,
      show_condition = not_in_mathzone,
    }
  ),

  s(
    {
      trig = "fig",
      name = "Figure",
      dscr = "Typst figure with caption",
    },
    fmt(
      [[
#figure(
  image("{}", width: {}),
  caption: [{}],
) <fig-{}>
      ]],
      {
        i(1, "path/to/image.png"),
        i(2, "80%"),
        i(3, "Caption"),
        i(4, "label"),
      }
    )
  ),

  s(
    {
      trig = "doc",
      name = "Bilingual Document Header",
      dscr = "Basic Typst page and bilingual EN/CJK font setup",
    },
    fmt(
      [[
#set page(paper: "a4", margin: 2.2cm, numbering: "1")
#set text(font: ("{}", "{}"), size: 11pt, lang: "{}")
#set par(justify: true, leading: 0.7em)
#set heading(numbering: "1.1")

= {}

{}
      ]],
      {
        i(1, "New Computer Modern"),
        i(2, "Noto Serif CJK SC"),
        i(3, "zh"),
        i(4, "Title"),
        i(0),
      }
    )
  ),
}

return M
