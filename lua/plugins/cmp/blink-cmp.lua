---@type LazyPluginSpec
local M = {
  "saghen/blink.cmp",
  cond = function()
    return vim.g.completion_engine == "blink"
  end,
  version = "1.*",
  dependencies = {
    -- Snippet engine (reuse existing LuaSnip)
    "L3MON4D3/LuaSnip",

    -- blink.compat: compatibility layer for nvim-cmp sources
    {
      "saghen/blink.compat",
      version = "2.*",
      lazy = true,
      opts = {},
    },

    -- Native blink community sources
    "giuxtaposition/blink-cmp-copilot", -- copilot
    "moyiz/blink-emoji.nvim", -- emoji
    "MahanRahmati/blink-nerdfont.nvim", -- nerdfont
    "niuiic/blink-cmp-rg.nvim", -- ripgrep
    "ribru17/blink-cmp-spell", -- spell
    "Kaiser-Yang/blink-cmp-git", -- git
    "disrupted/blink-cmp-conventional-commits", -- conventional commits
    "erooke/blink-cmp-latex", -- latex macros -> unicode symbols
    "marcoSven/blink-cmp-yanky", -- yanky history
    "jmbuhr/cmp-pandoc-references", -- pandoc references
    "Dynge/gitmoji.nvim", -- gitmoji

    -- nvim-cmp sources used via blink.compat
    "hrsh7th/cmp-calc",
    "amarz45/nvim-cmp-fonts",
    "hrsh7th/cmp-nvim-lsp-document-symbol",

    -- STATUS: [DISABLED] ray-x/cmp-treesitter crashes via blink.compat (params nil).
    -- Re-enable once a native blink treesitter source exists or compat is fixed.
    -- "ray-x/cmp-treesitter",

    -- dadbod (has native blink support)
    "kristijanhusak/vim-dadbod-completion",

    -- Copilot
    "zbirenbaum/copilot.lua",

    -- Colorful menu (supports blink.cmp natively)
    "xzbdmw/colorful-menu.nvim",

    --
    "benborla/at-file.nvim",
  },
  event = { "InsertEnter", "CmdlineEnter" },
}

M.config = function()
  -- Delegate <Tab>/<S-Tab> to tabout.nvim once its <Plug> mappings exist;
  -- otherwise return false so blink.cmp continues to "fallback". When loaded,
  -- tabout.nvim handles non-pair fallbacks via `act_as_tab` / `act_as_shift_tab`.
  local tabout_forward = function()
    if vim.fn.maparg("<Plug>(Tabout)", "i") == "" then
      return false
    end
    return vim.keycode "<Plug>(Tabout)"
  end

  local tabout_backward = function()
    if vim.fn.maparg("<Plug>(TaboutBack)", "i") == "" then
      return false
    end
    return vim.keycode "<Plug>(TaboutBack)"
  end

  local quoted_name = function(name)
    return "»" .. name .. "«"
  end

  local compare_leading_underscores = function(a, b)
    local _, a_underscores = a.label:find "^_+"
    local _, b_underscores = b.label:find "^_+"
    a_underscores = a_underscores or 0
    b_underscores = b_underscores or 0
    if a_underscores == b_underscores then
      return
    end
    return a_underscores < b_underscores
  end

  local CompletionItemKind = require("blink.cmp.types").CompletionItemKind
  local copilot_kind_idx = CompletionItemKind.Copilot
  if not copilot_kind_idx then
    copilot_kind_idx = #CompletionItemKind + 1
    CompletionItemKind[copilot_kind_idx] = "Copilot"
    CompletionItemKind.Copilot = copilot_kind_idx
  end

  local source_labels = {
    lsp = "LSP",
    lazydev = "LAZYDEV",
    snippets = "SNIPPET",
    buffer = "BUFFER",
    path = "PATH",
    calc = "CALC",
    emoji = "EMOJI",
    nerdfont = "NERD_FONT",
    fonts = "FONT",
    -- treesitter = "TREESITTER", -- disabled, see cmp-treesitter note in dependencies
    latex = "LATEX",
    rg = "RG",
    git = "GIT",
    spell = "SPELL",
    yank = "YANK",
    gitmoji = "GITMOJI",
    pandoc_references = "PANDOC_REFS",
    copilot = "COPILOT",
    conventional_commits = "CONVENTIONAL_COMMITS",
    dadbod = "DADBOD",
    nvim_lsp_document_symbol = "LSP_SYMBOL",
    cmdline = "CMDLINE",
    at_file = "AT_FILE",
  }

  local default_sources = {
    "lsp",
    "snippets",
    "buffer",
    "path",
    "calc",
    "fonts",
    -- "treesitter", -- disabled, see cmp-treesitter note in dependencies
    "rg",
    "git",
    "yank",
    "copilot",
    "at_file",
  }

  local commit_filetypes = { "gitcommit", "NeogitCommitMessage", "jjdescription" }
  local commit_sources = { "git", "conventional_commits", "gitmoji", "emoji", "spell" }
  local prose_doc_sources = { inherit_defaults = true, "pandoc_references", "emoji", "nerdfont", "latex", "spell" }
  local prose_text_sources = { inherit_defaults = true, "emoji", "nerdfont", "spell" }
  local tex_sources = { inherit_defaults = true, "latex", "spell" }

  local per_filetype_sources = {
    -- Match nvim-cmp: commit buffers only get commit-relevant sources, no noisy defaults
    gitcommit = commit_sources,
    NeogitCommitMessage = commit_sources,
    jjdescription = commit_sources,
    octo = prose_text_sources,
    text = prose_text_sources,
    lua = { inherit_defaults = true, "lazydev" },
    sql = { inherit_defaults = true, "dadbod" },
    markdown = prose_doc_sources,
    pandoc = prose_doc_sources,
    rmd = prose_doc_sources,
    quarto = prose_doc_sources,
    typst = prose_doc_sources,
    tex = tex_sources,
    plaintex = tex_sources,
    bib = tex_sources,
  }

  local providers = {
    -- Built-in sources with customized settings
    lsp = {
      name = "LSP",
      fallbacks = {}, -- always show buffer alongside LSP
      score_offset = 15,
    },
    lazydev = {
      name = "LazyDev",
      module = "lazydev.integrations.blink",
      score_offset = 100,
    },
    buffer = {
      name = "Buffer",
      score_offset = -3,
    },
    snippets = {
      name = "Snippet",
      score_offset = 8,
    },
    path = {
      name = "Path",
      score_offset = 3,
    },

    -- Native blink community sources
    copilot = {
      name = "Copilot",
      module = "blink-cmp-copilot",
      score_offset = 100,
      async = true,
      transform_items = function(_, items)
        for _, item in ipairs(items) do
          item.kind = copilot_kind_idx
        end
        return items
      end,
    },
    emoji = {
      name = "Emoji",
      module = "blink-emoji",
      score_offset = -5,
    },
    nerdfont = {
      name = "Nerdfont",
      module = "blink-nerdfont",
      score_offset = -5,
    },
    latex = {
      name = "Latex",
      module = "blink-cmp-latex",
      score_offset = -3,
      opts = {
        insert_command = false,
      },
    },
    rg = {
      name = "RG",
      module = "blink-cmp-rg",
      score_offset = -5,
      min_keyword_length = 4,
      async = true,
    },
    spell = {
      name = "Spell",
      module = "blink-cmp-spell",
      score_offset = -5,
    },
    git = {
      name = "Git",
      module = "blink-cmp-git",
      score_offset = -2,
      enabled = function()
        return vim.bo.filetype == "octo" or vim.tbl_contains(commit_filetypes, vim.bo.filetype)
      end,
    },
    conventional_commits = {
      name = "Conventional Commits",
      module = "blink-cmp-conventional-commits",
      score_offset = 5,
      enabled = function()
        return vim.tbl_contains(commit_filetypes, vim.bo.filetype)
      end,
    },
    yank = {
      name = "Yank",
      module = "blink-yanky",
      score_offset = -8,
      opts = {
        trigger_characters = { '"' },
      },
    },
    gitmoji = {
      name = "gitmoji",
      module = "gitmoji.blink",
      score_offset = 6,
      opts = {
        filetypes = commit_filetypes,
        completion = {
          append_space = false,
          complete_as = "emoji",
        },
      },
    },
    pandoc_references = {
      name = "Pandoc References",
      module = "cmp-pandoc-references.blink",
      score_offset = 6,
    },

    -- nvim-cmp sources via blink.compat
    calc = {
      name = "calc",
      module = "blink.compat.source",
      score_offset = -3,
    },
    nvim_lsp_document_symbol = {
      name = "nvim_lsp_document_symbol",
      module = "blink.compat.source",
      score_offset = -3,
    },
    -- treesitter = { -- disabled, see cmp-treesitter note in dependencies
    --   name = "treesitter",
    --   module = "blink.compat.source",
    --   score_offset = -7,
    -- },
    fonts = {
      name = "fonts",
      module = "blink.compat.source",
      score_offset = -5,
      enabled = function()
        return require("util.font_completion").is_enabled(0)
      end,
    },
    -- dadbod has native blink support
    dadbod = {
      name = "Dadbod",
      module = "vim_dadbod_completion.blink",
      score_offset = 5,
    },
    at_file = {
      name = "AtFile",
      module = "at-file",
      score_offset = 100,
      opts = {
        trigger = "@",
        insert_format = "relative",
        root = "auto",
        max_entries = 1000,
        cache_ttl_ms = 5000,
        -- enumerator = nil, -- see below
      },
    },
  }

  require("blink.cmp").setup {
    -- Use LuaSnip as snippet engine
    snippets = { preset = "luasnip" },

    -- Keymap: match nvim-cmp behavior
    -- nvim-cmp uses: C-k/C-j (prev/next), CR (accept), Tab/S-Tab (next/prev + snippet),
    -- C-b/C-f (scroll docs), C-Space (complete), C-e (abort)
    keymap = {
      preset = "none",
      ["<C-k>"] = { "select_prev", "fallback" },
      ["<C-j>"] = { "select_next", "fallback" },
      ["<CR>"] = { "accept", "fallback" },
      ["<Tab>"] = { "select_next", "snippet_forward", tabout_forward, "fallback" },
      ["<S-Tab>"] = { "select_prev", "snippet_backward", tabout_backward, "fallback" },
      ["<C-b>"] = { "scroll_documentation_up", "fallback" },
      ["<C-f>"] = { "scroll_documentation_down", "fallback" },
      ["<C-Space>"] = { "show", "show_documentation", "hide_documentation" },
      ["<C-e>"] = { "hide", "fallback" },
    },

    appearance = {
      use_nvim_cmp_as_default = true,
      nerd_font_variant = "mono",
      kind_icons = {
        Copilot = "",
        Text = "󰉿",
        Method = "󰆧",
        Function = "󰊕",
        Constructor = "",
        Field = "",
        Variable = "󰀫",
        Class = "󰠱",
        Interface = "",
        Module = "",
        Property = "󰜢",
        Unit = "󰑭",
        Value = "󰎠",
        Enum = "",
        Keyword = "󰌋",
        Snippet = "",
        Color = "󰏘",
        File = "󰈙",
        Reference = "",
        Folder = "󰉋",
        EnumMember = "",
        Constant = "󰏿",
        Struct = "",
        Event = "",
        Operator = "󰆕",
        TypeParameter = "",
      },
    },

    completion = {
      documentation = {
        auto_show = true,
        auto_show_delay_ms = 200,
        window = {
          border = { "╭", "─", "╮", "│", "╯", "─", "╰", "│" },
        },
      },
      ghost_text = { enabled = true },
      list = {
        selection = {
          preselect = true,
          auto_insert = false,
        },
      },
      menu = {
        draw = {
          -- Use colorful-menu.nvim for treesitter-highlighted labels
          components = {
            kind = {
              width = { max = 24 },
              ellipsis = false,
              text = function(ctx)
                return ctx.kind .. " " .. ctx.kind_icon
              end,
              highlight = function(ctx)
                return { { group = ctx.kind_hl, priority = 20000 } }
              end,
            },
            label = {
              width = { fill = true, max = 50 },
              text = function(ctx)
                return require("colorful-menu").blink_components_text(ctx)
              end,
              highlight = function(ctx)
                return require("colorful-menu").blink_components_highlight(ctx)
              end,
            },
            source_name = {
              width = { max = 12 },
              text = function(ctx)
                local label = source_labels[ctx.source_id]
                if label ~= nil then
                  return quoted_name(label)
                end
                return quoted_name((ctx.source_name or ctx.source_id):gsub("%s+", "_"):upper())
              end,
              highlight = "BlinkCmpSource",
            },
          },
          columns = {
            { "label", gap = 1 },
            { "kind", gap = 1 },
            { "source_name" },
          },
        },
      },
    },

    signature = {
      enabled = true,
      window = {
        border = "rounded",
      },
    },

    -- Sources configuration
    sources = {
      default = default_sources,
      per_filetype = per_filetype_sources,
      providers = providers,
    },

    -- Cmdline configuration
    cmdline = {
      enabled = true,
      keymap = { preset = "cmdline" },
      sources = function()
        local type = vim.fn.getcmdtype()
        if type == "/" or type == "?" then
          return { "nvim_lsp_document_symbol", "buffer" }
        end
        if type == ":" or type == "@" then
          return { "cmdline", "path" }
        end
        return {}
      end,
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = true,
          },
        },
        ghost_text = { enabled = true },
      },
    },

    fuzzy = {
      implementation = "prefer_rust_with_warning",
      -- Approximate the old nvim-cmp comparator chain with blink's sort list.
      -- `score` already includes blink's frecency/proximity bonuses, while
      -- per-provider `score_offset` keeps source-level priority tweaks.
      sorts = {
        "exact",
        "score",
        compare_leading_underscores,
        "sort_text",
        "kind",
        "label",
      },
    },
  }
end

return M
