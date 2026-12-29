local builtin = require "user.keymap.builtin"

local function peek_fold_or_hover()
  local ufo = require "ufo"
  local winid = ufo.peekFoldedLinesUnderCursor()
  if not winid then
    vim.lsp.buf.hover { border = "rounded" }
  end
end

local function cmd(command)
  return table.concat { "<Cmd>", command, "<CR>" }
end

---@type table<string, UserKeymapGroup[]>
return {
  ["nvim-dap"] = {
    {
      plugin = "nvim-dap",
      family = "plain",
      maps = {
        {
          mode = "n",
          lhs = "<F6>",
          rhs = function()
            require("dap").continue()
          end,
          desc = "Debug: Continue",
        },
        {
          mode = "n",
          lhs = "<F17>",
          rhs = function()
            require("dap").terminate()
          end,
          desc = "Debug: Terminate",
        },
        {
          mode = "n",
          lhs = "<F10>",
          rhs = function()
            require("dap").step_over()
          end,
          desc = "Debug: Step over",
        },
        {
          mode = "n",
          lhs = "<F11>",
          rhs = function()
            require("dap").step_into()
          end,
          desc = "Debug: Step into",
        },
        {
          mode = "n",
          lhs = "<F23>",
          rhs = function()
            require("dap").step_out()
          end,
          desc = "Debug: Step out",
        },
        {
          mode = "n",
          lhs = "<leader>DR",
          rhs = function()
            require("dap").repl.toggle()
          end,
          desc = "[D]ebug [R]EPL",
        },
        {
          mode = "n",
          lhs = "<leader>Dl",
          rhs = function()
            require("dap").run_last()
          end,
          desc = "[D]ebug run [l]ast",
        },
        {
          mode = "n",
          lhs = "<leader>Du",
          rhs = function()
            require("dapui").toggle()
          end,
          desc = "[D]ebug [u]i toggle",
        },
        {
          mode = { "n", "x" },
          lhs = "<leader>De",
          rhs = function()
            require("dapui").eval()
          end,
          desc = "[D]ebug [e]val",
        },
        {
          mode = "n",
          lhs = "<leader>Dc",
          rhs = function()
            require("dap").run_to_cursor()
          end,
          desc = "[D]ebug run to [c]ursor",
        },
        {
          mode = "n",
          lhs = "<leader>Dj",
          rhs = function()
            require("dap").down()
          end,
          desc = "[D]ebug stack down ([j])",
        },
        {
          mode = "n",
          lhs = "<leader>Dk",
          rhs = function()
            require("dap").up()
          end,
          desc = "[D]ebug stack up ([k])",
        },
      },
    },
  },
  ["dap-breakpoints"] = {
    {
      plugin = "dap-breakpoints.nvim",
      family = "plain",
      maps = {
        {
          mode = "n",
          lhs = "<F9>",
          rhs = function()
            require("dap-breakpoints.api").toggle_breakpoint()
          end,
          desc = "Debug: Toggle breakpoint",
        },
        {
          mode = "n",
          lhs = "<leader>Dp",
          rhs = function()
            require("dap-breakpoints.api").set_conditional_breakpoint()
          end,
          desc = "[D]ebug conditional [p]oint",
        },
        {
          mode = "n",
          lhs = "<leader>DP",
          rhs = function()
            require("dap-breakpoints.api").set_log_point()
          end,
          desc = "[D]ebug log [P]oint",
        },
        {
          mode = "n",
          lhs = "<leader>Da",
          rhs = function()
            require("dap-breakpoints.api").edit_property { all = true }
          end,
          desc = "[D]ebug [a]dvanced breakpoint",
        },
        {
          mode = "n",
          lhs = "<leader>Dr",
          rhs = function()
            require("dap-breakpoints.api").popup_reveal()
          end,
          desc = "[D]ebug [r]eveal breakpoint",
        },
        {
          mode = "n",
          lhs = "<leader>Dx",
          rhs = function()
            require("dap-breakpoints.virtual-text").clear_all()
            require("persistent-breakpoints.api").clear_all_breakpoints()
          end,
          desc = "[D]ebug clear ([x]) breakpoints",
        },
        {
          mode = "n",
          lhs = "<leader>DE",
          rhs = function()
            require("dap-breakpoints.api").edit_exception_filters()
          end,
          desc = "[D]ebug [E]xception filters",
        },
        {
          mode = "n",
          lhs = "<leader>Dn",
          rhs = function()
            require("plugins.keymap.demicolon").dap_breakpoint_jump(true)
          end,
          desc = "[D]ebug [n]ext breakpoint",
        },
        {
          mode = "n",
          lhs = "<leader>DN",
          rhs = function()
            require("plugins.keymap.demicolon").dap_breakpoint_jump(false)
          end,
          desc = "[D]ebug prev ([N]) breakpoint",
        },
      },
    },
  },
  ["nvim-spider"] = {
    {
      plugin = "nvim-spider",
      family = "plain",
      maps = {
        {
          mode = { "n", "o", "x" },
          lhs = "<M-w>",
          rhs = "<cmd>lua require('spider').motion('w')<CR>",
          desc = "Spider motion: w",
        },
        {
          mode = { "n", "o", "x" },
          lhs = "<M-e>",
          rhs = "<cmd>lua require('spider').motion('e')<CR>",
          desc = "Spider motion: e",
        },
        {
          mode = { "n", "o", "x" },
          lhs = "<M-b>",
          rhs = "<cmd>lua require('spider').motion('b')<CR>",
          desc = "Spider motion: b",
        },
      },
    },
  },
  ["nvim-ufo"] = {
    {
      plugin = "nvim-ufo",
      family = "z",
      maps = {
        {
          mode = "n",
          lhs = "zR",
          rhs = function()
            require("ufo").openAllFolds()
          end,
          desc = "UFO: Open all folds",
          conflict = { builtin = builtin.get("n", "zR") },
        },
        {
          mode = "n",
          lhs = "zM",
          rhs = function()
            require("ufo").closeAllFolds()
          end,
          desc = "UFO: Close all folds",
          conflict = { builtin = builtin.get("n", "zM") },
        },
        {
          mode = "n",
          lhs = "zr",
          rhs = function()
            require("ufo").openFoldsExceptKinds()
          end,
          desc = "UFO: Open folds except kinds",
          conflict = { builtin = builtin.get("n", "zr") },
        },
        {
          mode = "n",
          lhs = "zm",
          rhs = function()
            require("ufo").closeFoldsWith()
          end,
          desc = "UFO: Close folds with level",
          conflict = { builtin = builtin.get("n", "zm") },
        },
        {
          mode = "n",
          lhs = "K",
          rhs = peek_fold_or_hover,
          desc = "UFO: Peek folded lines or hover",
          conflict = { builtin = builtin.get("n", "K") },
        },
      },
    },
  },
  ["nvim-various-textobjs"] = {
    {
      plugin = "nvim-various-textobjs",
      family = "textobj",
      maps = {
        {
          mode = { "o", "x" },
          lhs = "ii",
          rhs = '<cmd>lua require("various-textobjs").indentation("inner", "inner")<CR>',
          desc = "inner indentation",
        },
        {
          mode = { "o", "x" },
          lhs = "ai",
          rhs = '<cmd>lua require("various-textobjs").indentation("outer", "inner")<CR>',
          desc = "outer indentation",
        },
        {
          mode = { "o", "x" },
          lhs = "aI",
          rhs = '<cmd>lua require("various-textobjs").indentation("outer", "outer")<CR>',
          desc = "outer indentation (expanded)",
        },
        {
          mode = { "o", "x" },
          lhs = "iI",
          rhs = '<cmd>lua require("various-textobjs").indentation("inner", "outer")<CR>',
          desc = "inner indentation (with outer border)",
        },
        {
          mode = { "o", "x" },
          lhs = "R",
          rhs = '<cmd>lua require("various-textobjs").restOfIndentation()<CR>',
          desc = "rest of indentation",
        },
        {
          mode = { "o", "x" },
          lhs = "ag",
          rhs = '<cmd>lua require("various-textobjs").greedyOuterIndentation("outer")<CR>',
          desc = "greedy outer indentation",
        },
        {
          mode = { "o", "x" },
          lhs = "ig",
          rhs = '<cmd>lua require("various-textobjs").greedyOuterIndentation("inner")<CR>',
          desc = "greedy inner indentation",
        },
        {
          mode = { "o", "x" },
          lhs = "iS",
          rhs = '<cmd>lua require("various-textobjs").subword("inner")<CR>',
          desc = "inner subword",
        },
        {
          mode = { "o", "x" },
          lhs = "aS",
          rhs = '<cmd>lua require("various-textobjs").subword("outer")<CR>',
          desc = "outer subword",
        },
        {
          mode = { "o", "x" },
          lhs = "C",
          rhs = '<cmd>lua require("various-textobjs").toNextClosingBracket()<CR>',
          desc = "to next closing bracket",
        },
        {
          mode = { "o", "x" },
          lhs = "io",
          rhs = '<cmd>lua require("various-textobjs").anyBracket("inner")<CR>',
          desc = "inner bracket",
        },
        {
          mode = { "o", "x" },
          lhs = "ao",
          rhs = '<cmd>lua require("various-textobjs").anyBracket("outer")<CR>',
          desc = "outer bracket",
        },
        {
          mode = { "o", "x" },
          lhs = "iq",
          rhs = '<cmd>lua require("various-textobjs").anyQuote("inner")<CR>',
          desc = "inner quote",
        },
        {
          mode = { "o", "x" },
          lhs = "aq",
          rhs = '<cmd>lua require("various-textobjs").anyQuote("outer")<CR>',
          desc = "outer quote",
        },
        {
          mode = { "o", "x" },
          lhs = "Q",
          rhs = '<cmd>lua require("various-textobjs").toNextQuotationMark()<CR>',
          desc = "to next quotation mark",
        },
        {
          mode = { "o", "x" },
          lhs = "r",
          rhs = '<cmd>lua require("various-textobjs").restOfParagraph()<CR>',
          desc = "rest of paragraph",
        },
        {
          mode = { "o", "x" },
          lhs = "gG",
          rhs = '<cmd>lua require("various-textobjs").entireBuffer()<CR>',
          desc = "entire buffer",
        },
        {
          mode = { "o", "x" },
          lhs = "i_",
          rhs = '<cmd>lua require("various-textobjs").lineCharacterwise("inner")<CR>',
          desc = "inner line characterwise",
        },
        {
          mode = { "o", "x" },
          lhs = "a_",
          rhs = '<cmd>lua require("various-textobjs").lineCharacterwise("outer")<CR>',
          desc = "outer line characterwise",
        },
        {
          mode = { "o", "x" },
          lhs = "|",
          rhs = '<cmd>lua require("various-textobjs").column("down")<CR>',
          desc = "column down",
        },
        {
          mode = { "o", "x" },
          lhs = "a|",
          rhs = '<cmd>lua require("various-textobjs").column("both")<CR>',
          desc = "column both directions",
        },
        {
          mode = { "o", "x" },
          lhs = "iv",
          rhs = '<cmd>lua require("various-textobjs").value("inner")<CR>',
          desc = "inner value",
        },
        {
          mode = { "o", "x" },
          lhs = "av",
          rhs = '<cmd>lua require("various-textobjs").value("outer")<CR>',
          desc = "outer value",
        },
        {
          mode = { "o", "x" },
          lhs = "ik",
          rhs = '<cmd>lua require("various-textobjs").key("inner")<CR>',
          desc = "inner key",
        },
        {
          mode = { "o", "x" },
          lhs = "ak",
          rhs = '<cmd>lua require("various-textobjs").key("outer")<CR>',
          desc = "outer key",
        },
        {
          mode = { "o", "x" },
          lhs = "L",
          rhs = '<cmd>lua require("various-textobjs").url()<CR>',
          desc = "url",
        },
        {
          mode = { "o", "x" },
          lhs = "in",
          rhs = '<cmd>lua require("various-textobjs").number("inner")<CR>',
          desc = "inner number",
        },
        {
          mode = { "o", "x" },
          lhs = "an",
          rhs = '<cmd>lua require("various-textobjs").number("outer")<CR>',
          desc = "outer number",
        },
        {
          mode = { "o", "x" },
          lhs = "!",
          rhs = '<cmd>lua require("various-textobjs").diagnostic()<CR>',
          desc = "diagnostic",
        },
        {
          mode = { "o", "x" },
          lhs = "iz",
          rhs = '<cmd>lua require("various-textobjs").closedFold("inner")<CR>',
          desc = "inner closed fold",
        },
        {
          mode = { "o", "x" },
          lhs = "az",
          rhs = '<cmd>lua require("various-textobjs").closedFold("outer")<CR>',
          desc = "outer closed fold",
        },
        {
          mode = { "o", "x" },
          lhs = "im",
          rhs = '<cmd>lua require("various-textobjs").chainMember("inner")<CR>',
          desc = "inner chain member",
        },
        {
          mode = { "o", "x" },
          lhs = "am",
          rhs = '<cmd>lua require("various-textobjs").chainMember("outer")<CR>',
          desc = "outer chain member",
        },
        {
          mode = { "o", "x" },
          lhs = "gw",
          rhs = '<cmd>lua require("various-textobjs").visibleInWindow()<CR>',
          desc = "visible in window",
        },
        {
          mode = { "o", "x" },
          lhs = "gW",
          rhs = '<cmd>lua require("various-textobjs").restOfWindow()<CR>',
          desc = "rest of window",
        },
        {
          mode = { "o", "x" },
          lhs = "g;",
          rhs = '<cmd>lua require("various-textobjs").lastChange()<CR>',
          desc = "last change",
        },
        {
          mode = { "o", "x" },
          lhs = "iN",
          rhs = '<cmd>lua require("various-textobjs").notebookCell("inner")<CR>',
          desc = "inner notebook cell",
        },
        {
          mode = { "o", "x" },
          lhs = "aN",
          rhs = '<cmd>lua require("various-textobjs").notebookCell("outer")<CR>',
          desc = "outer notebook cell",
        },
        {
          mode = { "o", "x" },
          lhs = ".",
          rhs = '<cmd>lua require("various-textobjs").emoji()<CR>',
          desc = "emoji",
        },
        {
          mode = { "o", "x" },
          lhs = "i,",
          rhs = '<cmd>lua require("various-textobjs").argument("inner")<CR>',
          desc = "inner argument",
        },
        {
          mode = { "o", "x" },
          lhs = "a,",
          rhs = '<cmd>lua require("various-textobjs").argument("outer")<CR>',
          desc = "outer argument",
        },
        {
          mode = { "o", "x" },
          lhs = "iF",
          rhs = '<cmd>lua require("various-textobjs").filepath("inner")<CR>',
          desc = "inner filepath",
        },
        {
          mode = { "o", "x" },
          lhs = "aF",
          rhs = '<cmd>lua require("various-textobjs").filepath("outer")<CR>',
          desc = "outer filepath",
        },
        {
          mode = { "o", "x" },
          lhs = "i#",
          rhs = '<cmd>lua require("various-textobjs").color("inner")<CR>',
          desc = "inner color",
        },
        {
          mode = { "o", "x" },
          lhs = "a#",
          rhs = '<cmd>lua require("various-textobjs").color("outer")<CR>',
          desc = "outer color",
        },
        {
          mode = { "o", "x" },
          lhs = "iD",
          rhs = '<cmd>lua require("various-textobjs").doubleSquareBrackets("inner")<CR>',
          desc = "inner double square brackets",
        },
        {
          mode = { "o", "x" },
          lhs = "aD",
          rhs = '<cmd>lua require("various-textobjs").doubleSquareBrackets("outer")<CR>',
          desc = "outer double square brackets",
        },
      },
    },
  },
  ["sibling-swap.nvim"] = {
    {
      plugin = "sibling-swap.nvim",
      family = "plain",
      maps = {
        {
          mode = "n",
          lhs = "<leader>[",
          rhs = function()
            require("sibling-swap").swap_with_left()
          end,
          desc = "swap sibling left ([[]",
        },
        {
          mode = "n",
          lhs = "<leader>]",
          rhs = function()
            require("sibling-swap").swap_with_right()
          end,
          desc = "swap sibling right ([]]",
        },
      },
    },
  },
  ["toggleterm.nvim"] = {
    {
      plugin = "toggleterm.nvim",
      family = "plain",
      maps = {
        {
          mode = "n",
          lhs = "<C-\\>",
          rhs = function()
            require("util.toggleterm").toggle(vim.v.count)
          end,
          desc = "Toggle floating terminal",
        },
        {
          mode = { "i", "t" },
          lhs = "<C-\\><C-\\>",
          rhs = function()
            require("util.toggleterm").toggle(vim.v.count)
          end,
          desc = "Toggle floating terminal",
        },
        {
          mode = { "n", "i", "t" },
          lhs = "<F12>",
          rhs = function()
            require("util.toggleterm").toggle(vim.v.count)
          end,
          desc = "Terminal: Toggle / restore",
        },
        {
          mode = { "n", "i", "t" },
          lhs = "<S-F12>",
          rhs = function()
            require("util.toggleterm").new_tagged()
          end,
          desc = "Terminal: New tagged terminal",
        },
        {
          mode = { "n", "i", "t" },
          lhs = "<F24>",
          rhs = function()
            require("util.toggleterm").new_tagged()
          end,
          desc = "Terminal: New tagged terminal (Shift-F12)",
        },
      },
    },
  },
  ["windows.nvim"] = {
    {
      plugin = "windows.nvim",
      family = "plain",
      maps = {
        {
          mode = "n",
          lhs = "<C-w>z",
          rhs = cmd "WindowsMaximize",
          desc = "Windows: Maximize",
          conflict = { builtin = builtin.get("n", "<C-w>z") },
        },
        {
          mode = "n",
          lhs = "<C-w>_",
          rhs = cmd "WindowsMaximizeVertically",
          desc = "Windows: Maximize vertically",
          conflict = { builtin = builtin.get("n", "<C-w>_") },
        },
        {
          mode = "n",
          lhs = "<C-w>|",
          rhs = cmd "WindowsMaximizeHorizontally",
          desc = "Windows: Maximize horizontally",
          conflict = { builtin = builtin.get("n", "<C-w>|") },
        },
        {
          mode = "n",
          lhs = "<C-w>=",
          rhs = cmd "WindowsEqualize",
          desc = "Windows: Equalize",
          conflict = { builtin = builtin.get("n", "<C-w>=") },
        },
      },
    },
  },
}
