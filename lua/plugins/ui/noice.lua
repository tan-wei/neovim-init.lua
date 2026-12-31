---@type LazyPluginSpec
local M = {
  "folke/noice.nvim",
  dependencies = {
    "MunifTanjim/nui.nvim",
    {
      "rcarriga/nvim-notify",
      config = function()
        local function normal_background_colour()
          local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })

          if normal.bg then
            return string.format("#%06x", normal.bg)
          end

          return "#000000"
        end

        local function link_notify_highlights()
          local levels = {
            ERROR = "DiagnosticSignError",
            WARN = "DiagnosticSignWarn",
            INFO = "DiagnosticSignInfo",
            DEBUG = "DiagnosticSignHint",
            TRACE = "DiagnosticSignHint",
          }

          for level, target in pairs(levels) do
            vim.api.nvim_set_hl(0, "Notify" .. level .. "Border", { link = target })
          end
        end

        require("notify").setup {
          background_colour = normal_background_colour,
        }
        link_notify_highlights()
        vim.api.nvim_create_autocmd("ColorScheme", {
          group = vim.api.nvim_create_augroup("UserNotifyHighlights", { clear = true }),
          callback = link_notify_highlights,
        })
      end,
    },
  },
  event = "VeryLazy",
}

M.config = function()
  local use_cmp = vim.g.completion_engine ~= "blink"

  require("noice").setup {
    lsp = {
      progress = {
        -- Render LSP progress in noice's bottom-right `mini` toast instead of
        -- lualine so long messages stay fixed in place and never squeeze badges.
        enabled = true,
        view = "mini",
        throttle = 1000 / 30,
      },
      override = {
        ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
        ["vim.lsp.util.stylize_markdown"] = true,
        ["cmp.entry.get_documentation"] = use_cmp,
      },
      signature = {
        enabled = false,
      },
    },
    format = {
      spinner = {
        name = "moon",
      },
    },
    routes = {
      {
        filter = {
          event = { "msg_show", "notify" },
          cond = function(message)
            local content = message:content()
            return type(content) == "string"
              and content:find("UnhandledPromiseRejection", 1, true) ~= nil
              and content:find("not indexed", 1, true) ~= nil
          end,
        },
        opts = { skip = true },
      },
      {
        filter = {
          event = "msg_show",
          kind = "search_count",
        },
        opts = { skip = true },
      },
      {
        filter = {
          event = { "msg_show", "notify" },
          find = "checkhealth vim%.deprecated",
        },
        opts = { skip = true },
      },
      {
        filter = {
          event = "notify",
          min_height = 18,
          cond = function(message)
            local title = message.opts and message.opts.title
            return type(title) == "string" and vim.startswith(title, "Just:")
          end,
        },
        view = "split",
      },
    },
    presets = {
      bottom_search = true,
      command_palette = true,
      long_message_to_split = true,
      inc_rename = false,
      lsp_doc_border = false,
    },
  }
end

return M
