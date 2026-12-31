---@param name string
---@return integer
local function augroup(name)
  return vim.api.nvim_create_augroup("user_" .. name, { clear = true })
end

local general_group = augroup "general"

local function detect_template_suffix_filetype(path, bufnr)
  local real_path = path:gsub("%.sample$", ""):gsub("%.example$", "")
  -- Skip bare `.sample`/`.example` files whose stripped path ends at a directory separator.
  if real_path == "" or real_path == path or real_path:sub(-1) == "/" or real_path:sub(-1) == "\\" then
    return nil
  end
  return vim.filetype.match { filename = real_path, buf = bufnr }
end

vim.filetype.add {
  extension = {
    sample = detect_template_suffix_filetype,
    example = detect_template_suffix_filetype,
  },
  pattern = {
    [".*/%.vscode/launch%.json"] = "jsonc",
    [".*/%.vscode/tasks%.json"] = "jsonc",
  },
}

vim.api.nvim_create_user_command("DebugConfigCreate", function()
  require("util.debug_project").create()
end, { desc = "Create project debug launch and task configs" })

vim.api.nvim_create_user_command("EnvInfo", function()
  require("util.env_info").open()
end, { desc = "Inspect OS, client, and provider probe results" })

vim.api.nvim_create_user_command("CleanLogs", function(cmd_opts)
  require("util.logs").clean { delete = cmd_opts.bang }
end, {
  bang = true,
  desc = "Truncate Neovim state/LSP log files (use :CleanLogs! to delete them)",
})

require("user.profile").setup_commands()

vim.api.nvim_create_user_command("ColorschemePicker", function()
  require("util.colorschemes").pick()
end, { desc = "Pick a registered colorscheme with live preview" })

vim.api.nvim_create_user_command("BufCloseMenu", function()
  require("util.buffer_close").open_menu()
end, { desc = "Open VSCode-style batch buffer close menu" })

vim.api.nvim_create_user_command("BufCloseOutsideCwd", function()
  require("util.buffer_close").close_outside_cwd()
end, { desc = "Close all buffers outside the current working directory" })

vim.api.nvim_create_user_command("MdToPdf", function(cmd_opts)
  local backend = cmd_opts.args ~= "" and cmd_opts.args or "auto"
  require("util.md_pdf").export {
    backend = backend,
    open = not cmd_opts.bang,
  }
end, {
  nargs = "?",
  bang = true,
  complete = function(arg_lead)
    return require("util.md_pdf").complete_backends(arg_lead)
  end,
  desc = "Export Markdown to PDF via typst or headless Chromium (bang skips opening)",
})

require("user.keymap.registry").attach_on_filetype("markdown", "markdown")

local auxiliary_close_filetypes = {
  help = true,
  lspinfo = true,
  man = true,
  qf = true,
}

---@param buf integer
---@param rhs string|function
---@param desc string
local function map_close_with_q(buf, rhs, desc)
  vim.keymap.set("n", "q", rhs, {
    buffer = buf,
    silent = true,
    nowait = true,
    desc = desc,
  })
end

local function close_current_health_view()
  if vim.fn.tabpagenr "$" > 1 then
    vim.cmd "tabclose"
    return
  end

  vim.cmd "close"
end

local spell_comment_filetypes = {
  "bash",
  "c",
  "cmake",
  "cpp",
  "go",
  "javascript",
  "javascriptreact",
  "lua",
  "python",
  "rust",
  "sh",
  "toml",
  "typescript",
  "typescriptreact",
  "vim",
  "yaml",
  "zsh",
}

vim.api.nvim_create_autocmd("FileType", {
  group = general_group,
  pattern = { "qf", "help", "man", "lspinfo", "checkhealth" },
  desc = "Close auxiliary views with q",
  callback = function(args)
    if vim.bo[args.buf].filetype == "checkhealth" then
      map_close_with_q(args.buf, close_current_health_view, "Close health tab")
      return
    end

    map_close_with_q(args.buf, "<cmd>close<cr>", "Close auxiliary window")
  end,
})

vim.api.nvim_create_autocmd("BufWinEnter", {
  group = general_group,
  desc = "Close transient floating scratch windows with q",
  callback = function(args)
    local buf = args.buf
    if auxiliary_close_filetypes[vim.bo[buf].filetype] or vim.bo[buf].filetype == "checkhealth" then
      return
    end

    local win_config = vim.api.nvim_win_get_config(0)
    local is_transient_float = win_config.relative ~= ""
      and vim.bo[buf].buftype == "nofile"
      and not vim.bo[buf].modifiable

    if is_transient_float then
      map_close_with_q(buf, "<cmd>close<cr>", "Close transient window")
    end
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = general_group,
  desc = "Avoid continuing comments on new lines",
  callback = function()
    vim.opt_local.formatoptions:remove { "c", "r", "o" }
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = general_group,
  pattern = spell_comment_filetypes,
  desc = "Enable spell checking for comment spell regions in common code files",
  callback = function()
    vim.opt_local.spell = true
  end,
})

vim.api.nvim_create_autocmd("FileType", {
  group = general_group,
  pattern = "qf",
  desc = "Keep quickfix windows out of buffer lists",
  callback = function(args)
    vim.bo[args.buf].buflisted = false
  end,
})

local saved_alpha_showtabline = nil

vim.api.nvim_create_autocmd("User", {
  group = augroup "alpha",
  pattern = "AlphaReady",
  desc = "Hide the tabline while Alpha is visible",
  callback = function(args)
    local buffer = args.buf ~= 0 and args.buf or vim.api.nvim_get_current_buf()
    if saved_alpha_showtabline == nil then
      saved_alpha_showtabline = vim.o.showtabline
    end

    vim.o.showtabline = 0

    vim.api.nvim_create_autocmd("BufUnload", {
      group = augroup "alpha_restore",
      buffer = buffer,
      once = true,
      desc = "Restore the tabline after Alpha closes",
      callback = function()
        if saved_alpha_showtabline ~= nil then
          vim.o.showtabline = saved_alpha_showtabline
          saved_alpha_showtabline = nil
        end
      end,
    })
  end,
})

-- Make them winfixbuf, alternative to stickybuf.nvim
-- vim.api.nvim_create_autocmd("BufEnter", {
--   callback = function()
--     if vim.list_contains({ "NvimTree", "OverseerList", "aerial", "toggleterm", "dbui", "dbout" }, vim.bo.filetype) then
--       vim.wo.winfixbuf = true
--     end
--   end,
-- })
