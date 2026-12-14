---@type LazyPluginSpec
local M = {
  "kevinhwang91/nvim-ufo",
  dependencies = {
    "kevinhwang91/promise-async",
    "luukvbaal/statuscol.nvim",
  },
  event = "VeryLazy",
}

M.config = function()
  local provider_ft_map = {
    vim = "indent",
    python = { "indent" },
    git = "",
    lua = { "lsp", "treesitter" },
    rust = { "lsp", "treesitter" },
    c = { "lsp", "treesitter" },
    cpp = { "lsp", "treesitter" },
  }

  local close_fold_kinds_for_ft = {
    default = { "imports", "comment" },
  }

  local ufo = require "ufo"

  local fill_char = "•"
  local fill_char_width = vim.fn.strdisplaywidth(fill_char)
  local matchup_patterns = {
    { "{", "}" },
    { "%(", ")" },
    { "%[", "]" },
  }

  local function detect_closing_delimiter(bufnr, start_text, end_lnum)
    if not start_text or not end_lnum then
      return nil
    end

    local end_line = vim.api.nvim_buf_get_lines(bufnr, end_lnum - 1, end_lnum, false)[1]
    if not end_line then
      return nil
    end

    local trimmed_end = vim.trim(end_line)
    for _, pair in ipairs(matchup_patterns) do
      local open_pat, close_str = pair[1], pair[2]
      local _, open_count = start_text:gsub(open_pat, "")
      local _, close_count = start_text:gsub("%" .. close_str, "")
      if open_count > close_count and trimmed_end:sub(1, #close_str) == close_str then
        return " ... " .. close_str
      end
    end

    return nil
  end

  local function format_percentage(folded_lines, total_lines)
    if total_lines <= 0 then
      return "0%"
    end

    local ratio = 100 * folded_lines / total_lines
    local whole = math.floor(ratio)
    if whole == 0 then
      return string.format("%.1f%%", ratio):gsub("^0", "")
    elseif whole < 10 then
      return string.format(" %d%%", whole)
    end
    return string.format("%d%%", whole)
  end

  local function fold_virt_text_handler(virt_text, lnum, end_lnum, width, truncate, ctx)
    local bufnr = ctx and ctx.bufnr or 0
    local folded_lines = end_lnum - lnum + 1
    local total_lines = vim.api.nvim_buf_line_count(bufnr)
    local info_text = string.format(" %d lines: %s ", folded_lines, format_percentage(folded_lines, total_lines))
    local tail_fill = string.rep(fill_char, 3)
    local right_width = vim.fn.strdisplaywidth(info_text) + vim.fn.strdisplaywidth(tail_fill)

    local close_delim = detect_closing_delimiter(bufnr, ctx and ctx.text or nil, end_lnum)
    local close_width = close_delim and vim.fn.strdisplaywidth(close_delim) or 0
    local min_gap = 1
    local target_width = math.max(0, width - right_width - close_width - min_gap)

    local new_virt_text = {}
    local cur_width = 0

    for _, chunk in ipairs(virt_text) do
      local chunk_text = chunk[1]
      local chunk_width = vim.fn.strdisplaywidth(chunk_text)
      if target_width > cur_width + chunk_width then
        table.insert(new_virt_text, chunk)
        cur_width = cur_width + chunk_width
      else
        chunk_text = truncate(chunk_text, target_width - cur_width)
        local hl_group = chunk[2]
        table.insert(new_virt_text, { chunk_text, hl_group })
        cur_width = cur_width + vim.fn.strdisplaywidth(chunk_text)
        break
      end
    end

    if close_delim and cur_width + close_width < width - right_width then
      table.insert(new_virt_text, { close_delim, "Comment" })
      cur_width = cur_width + close_width
    end

    local remaining = width - cur_width - right_width
    if remaining >= 2 then
      local fill_count = math.floor((remaining - 1) / fill_char_width)
      if fill_count > 0 then
        table.insert(new_virt_text, { " " .. string.rep(fill_char, fill_count), "Comment" })
      else
        table.insert(new_virt_text, { string.rep(" ", remaining), "Comment" })
      end
    elseif remaining == 1 then
      table.insert(new_virt_text, { " ", "Comment" })
    end

    table.insert(new_virt_text, { info_text, "MoreMsg" })
    table.insert(new_virt_text, { tail_fill, "Comment" })
    return new_virt_text
  end

  ufo.setup {
    open_fold_hl_timeout = 150,
    close_fold_kinds_for_ft = close_fold_kinds_for_ft,
    fold_virt_text_handler = fold_virt_text_handler,
    preview = {
      win_config = {
        border = { "", "─", "", "", "", "─", "", "" },
        winhighlight = "Normal:Folded",
        winblend = 0,
      },
      mappings = {
        scrollU = "<C-u>",
        scrollD = "<C-d>",
        jumpTop = "[",
        jumpBot = "]",
      },
    },
    provider_selector = function(bufnr, filetype, buftype)
      if vim.bo[bufnr].buftype == "nofile" then
        return ""
      end
      return provider_ft_map[filetype] or { "treesitter", "indent" }
    end,
  }

  local builtin = require "statuscol.builtin"
  require("statuscol").setup {
    relculright = true,
    segments = {
      { text = { builtin.foldfunc }, click = "v:lua.ScFa" },
      { text = { "%s" }, click = "v:lua.ScSa" },
      { text = { builtin.lnumfunc, " " }, click = "v:lua.ScLa" },
    },
    setopt = true,
  }

  -- Disable automatic fold all for open a new buffer, ref: https://github.com/kevinhwang91/nvim-ufo/issues/83
  -- local function applyFoldsAndThenCloseAllFolds(bufnr, providerName)
  --   require "async"(function()
  --     bufnr = bufnr or vim.api.nvim_get_current_buf()
  --     -- make sure buffer is attached
  --     require("ufo").attach(bufnr)
  --     -- getFolds return Promise if providerName == 'lsp'
  --     local ok, ranges = pcall(await, require("ufo").getFolds(bufnr, providerName))
  --     if ok and ranges then
  --       ok = require("ufo").applyFolds(bufnr, ranges)
  --       if ok then
  --         require("ufo").closeAllFolds()
  --       end
  --     else
  --       local ranges = await(require("ufo").getFolds(bufnr, "indent"))
  --       local ok = require("ufo").applyFolds(bufnr, ranges)
  --       if ok then
  --         require("ufo").closeAllFolds()
  --       end
  --     end
  --   end)
  -- end
  --
  -- vim.api.nvim_create_autocmd("BufRead", {
  --   pattern = "*",
  --   callback = function(e)
  --     applyFoldsAndThenCloseAllFolds(e.buf, "lsp")
  --   end,
  -- })
end

M.keys = require("user.keymap.registry").lazy_keys "nvim-ufo"

return M
