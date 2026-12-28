local builtin = require "user.keymap.builtin"

local silent_opts = { silent = true }

local function hurl_cmd(cmd)
  return function()
    if not require("util.provider").executable_exist "hurl" then
      vim.notify(
        "`hurl` CLI is not installed. Install it (e.g. `brew install hurl`) to run HTTP requests.",
        vim.log.levels.WARN,
        { title = "hurl.nvim" }
      )
      return
    end
    vim.cmd(cmd)
  end
end

---@type table<string, UserKeymapGroup[]>
return {
  ["hurl.nvim"] = {
    {
      plugin = "hurl.nvim",
      family = "buffer",
      maps = {
        {
          mode = "n",
          lhs = "<localleader>hA",
          rhs = hurl_cmd "HurlRunner",
          desc = "[h]ttp run [A]ll requests",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>ha",
          rhs = hurl_cmd "HurlRunnerAt",
          desc = "[h]ttp run request [a]t cursor",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>ht",
          rhs = hurl_cmd "HurlRunnerToEntry",
          desc = "[h]ttp run [t]o entry",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hT",
          rhs = hurl_cmd "HurlRunnerToEnd",
          desc = "[h]ttp run [T]o end",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hr",
          rhs = hurl_cmd "HurlRerun",
          desc = "[h]ttp [r]erun last request",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hl",
          rhs = "<cmd>HurlShowLastResponse<CR>",
          desc = "[h]ttp show [l]ast response",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hm",
          rhs = "<cmd>HurlToggleMode<CR>",
          desc = "[h]ttp toggle popup/split [m]ode",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>he",
          rhs = "<cmd>HurlSelectEnvFile<CR>",
          desc = "[h]ttp select [e]nv file",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hv",
          rhs = "<cmd>HurlManageVariable<CR>",
          desc = "[h]ttp manage [v]ariables",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>hV",
          rhs = hurl_cmd "HurlVerbose",
          desc = "[h]ttp run [V]erbose",
          opts = silent_opts,
        },
        {
          mode = "x",
          lhs = "<localleader>h",
          rhs = function()
            if not require("util.provider").executable_exist "hurl" then
              vim.notify(
                "`hurl` CLI is not installed. Install it (e.g. `brew install hurl`) to run HTTP requests.",
                vim.log.levels.WARN,
                { title = "hurl.nvim" }
              )
              return
            end
            vim.api.nvim_feedkeys(":HurlRunner\r", "n", false)
          end,
          desc = "[h]ttp run visual selection",
          opts = silent_opts,
        },
      },
    },
  },
  ["bullets.vim"] = {
    {
      plugin = "bullets.vim",
      family = "buffer",
      maps = {
        {
          mode = "n",
          lhs = "<localleader>x",
          rhs = "<Plug>(bullets-toggle-checkbox)",
          desc = "toggle checkbo[x]",
          opts = { remap = true, silent = true },
        },
      },
    },
  },
  ["checkmate.nvim"] = {
    {
      plugin = "checkmate.nvim",
      family = "buffer",
      maps = {
        {
          mode = { "n", "v" },
          lhs = "<localleader>Tt",
          rhs = "<cmd>Checkmate toggle<CR>",
          desc = "[T]odo [t]oggle",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>Tc",
          rhs = "<cmd>Checkmate check<CR>",
          desc = "[T]odo [c]heck",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>Tu",
          rhs = "<cmd>Checkmate uncheck<CR>",
          desc = "[T]odo [u]ncheck",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>T=",
          rhs = "<cmd>Checkmate cycle_next<CR>",
          desc = "[T]odo cycle next ([=])",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>T-",
          rhs = "<cmd>Checkmate cycle_previous<CR>",
          desc = "[T]odo cycle prev ([-])",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>Tn",
          rhs = "<cmd>Checkmate create<CR>",
          desc = "[T]odo [n]ew",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>Tr",
          rhs = "<cmd>Checkmate remove<CR>",
          desc = "[T]odo [r]emove marker",
          opts = silent_opts,
        },
        {
          mode = { "n", "v" },
          lhs = "<localleader>TR",
          rhs = "<cmd>Checkmate remove_all_metadata<CR>",
          desc = "[T]odo [R]emove all metadata",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>Ta",
          rhs = "<cmd>Checkmate archive<CR>",
          desc = "[T]odo [a]rchive completed",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>TF",
          rhs = "<cmd>Checkmate select_todo<CR>",
          desc = "[T]odo [F]ind / select",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>Tv",
          rhs = "<cmd>Checkmate metadata select_value<CR>",
          desc = "[T]odo metadata [v]alue",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>T]",
          rhs = "<cmd>Checkmate metadata jump_next<CR>",
          desc = "[T]odo next metadata []]",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>T[",
          rhs = "<cmd>Checkmate metadata jump_previous<CR>",
          desc = "[T]odo prev metadata [[]",
          opts = silent_opts,
        },
      },
    },
  },
  ["decisive.nvim"] = {
    {
      plugin = "decisive.nvim",
      family = "buffer",
      maps = {
        {
          mode = "n",
          lhs = "<localleader>ta",
          rhs = function()
            require("decisive").align_csv {}
          end,
          desc = "[t]able [a]lign CSV columns",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>tA",
          rhs = function()
            require("decisive").align_csv_clear {}
          end,
          desc = "[t]able clear [A]lign CSV",
          opts = silent_opts,
        },
      },
    },
  },
  lsp = {
    {
      plugin = "lsp",
      family = "buffer",
      maps = {
        {
          mode = "n",
          lhs = "gD",
          rhs = function()
            vim.lsp.buf.declaration()
          end,
          desc = "LSP: Declaration",
          opts = silent_opts,
          conflict = { builtin = builtin.get("n", "gD") },
        },
        {
          mode = "n",
          lhs = "gd",
          rhs = function()
            require("user.lsp.handlers").goto_definition()
          end,
          desc = "LSP: Definition",
          opts = silent_opts,
          conflict = { builtin = builtin.get("n", "gd") },
        },
        {
          mode = "n",
          lhs = "gI",
          rhs = function()
            vim.lsp.buf.implementation()
          end,
          desc = "LSP: Implementation",
          opts = silent_opts,
          conflict = { builtin = builtin.get("n", "gI") },
        },
        {
          mode = "n",
          lhs = "gr",
          rhs = function()
            vim.lsp.buf.references()
          end,
          desc = "LSP: References",
          opts = silent_opts,
          conflict = { builtin = builtin.get("n", "gr") },
        },
        {
          mode = "n",
          lhs = "gl",
          rhs = function()
            vim.diagnostic.open_float()
          end,
          desc = "LSP: Diagnostics",
          opts = silent_opts,
          conflict = {
            note = "Reviewed normal-mode g-family slot before reusing it for diagnostics",
          },
        },
      },
    },
  },
  ["toggleterm.nvim"] = {
    {
      plugin = "toggleterm.nvim",
      family = "buffer",
      maps = {
        {
          mode = "t",
          lhs = "<Esc>",
          rhs = [[<C-\><C-n>]],
          desc = "Terminal: Exit terminal mode",
        },
        {
          mode = "t",
          lhs = "jk",
          rhs = [[<C-\><C-n>]],
          desc = "Terminal: Exit terminal mode",
        },
        {
          mode = "t",
          lhs = "<C-h>",
          rhs = [[<C-\><C-n><C-W>h]],
          desc = "Terminal: Move to left window",
        },
        {
          mode = "t",
          lhs = "<C-j>",
          rhs = [[<C-\><C-n><C-W>j]],
          desc = "Terminal: Move to lower window",
        },
        {
          mode = "t",
          lhs = "<C-k>",
          rhs = [[<C-\><C-n><C-W>k]],
          desc = "Terminal: Move to upper window",
        },
        {
          mode = "t",
          lhs = "<C-l>",
          rhs = [[<C-\><C-n><C-W>l]],
          desc = "Terminal: Move to right window",
        },
        {
          mode = { "n", "t" },
          lhs = "<M-n>",
          rhs = function()
            require("util.toggleterm").cycle(1)
          end,
          desc = "Terminal: Next terminal",
          conflict = {
            note = "Shadows vim-illuminate <M-n> inside toggleterm buffers where LSP references do not apply",
          },
        },
        {
          mode = { "n", "t" },
          lhs = "<M-p>",
          rhs = function()
            require("util.toggleterm").cycle(-1)
          end,
          desc = "Terminal: Previous terminal",
          conflict = {
            note = "Shadows vim-illuminate <M-p> inside toggleterm buffers where LSP references do not apply",
          },
        },
        {
          mode = { "n", "t" },
          lhs = "<M-s>",
          rhs = function()
            require("util.toggleterm").select()
          end,
          desc = "Terminal: Select terminal",
        },
        {
          mode = { "n", "t" },
          lhs = "<M-r>",
          rhs = function()
            require("util.toggleterm").rename()
          end,
          desc = "Terminal: Rename tag",
        },
      },
    },
  },
  ["typst-preview.nvim"] = {
    {
      plugin = "typst-preview.nvim",
      family = "buffer",
      maps = {
        {
          mode = "n",
          lhs = "<localleader>pt",
          rhs = "<cmd>TypstPreviewToggle<CR>",
          desc = "[p]review [t]oggle",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>ps",
          rhs = "<cmd>TypstPreviewSyncCursor<CR>",
          desc = "[p]review [s]ync cursor",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>pf",
          rhs = "<cmd>TypstPreviewFollowCursorToggle<CR>",
          desc = "[p]review [f]ollow cursor toggle",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>pm",
          rhs = "<cmd>TypstPinMain<CR>",
          desc = "[p]review pin [m]ain file",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>pM",
          rhs = "<cmd>TypstUnpinMain<CR>",
          desc = "[p]review unpin [M]ain file",
          opts = silent_opts,
        },
        {
          mode = "n",
          lhs = "<localleader>pe",
          rhs = "<cmd>TypstExportPdf<CR>",
          desc = "[p]review [e]xport PDF",
          opts = silent_opts,
        },
      },
    },
  },
}
