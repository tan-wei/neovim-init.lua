---@type table<string, fun(...: any): any>
local M = {}

local os_util = require "util.os"

local function is_non_empty(value)
  return type(value) == "string" and value ~= ""
end

local function is_posix_path(value)
  return is_non_empty(value) and value:sub(1, 1) == "/"
end

local function is_windows_path(value)
  return is_non_empty(value) and value:match "^[A-Za-z]:[\\/]" ~= nil
end

---@return string|nil
local function get_attached_gui_name()
  for _, ui in ipairs(vim.api.nvim_list_uis()) do
    if ui.chan and ui.chan > 0 then
      local ok, info = pcall(vim.api.nvim_get_chan_info, ui.chan)
      local name = ok and info and info.client and info.client.name or nil
      if is_non_empty(name) and name ~= "nvim-tui" then
        return name:lower()
      end
    end
  end

  return nil
end

---@param value string|nil
---@return string|nil
local function normalize_terminal_name(value)
  if not is_non_empty(value) then
    return nil
  end

  local lower = value:lower()
  if lower == "kitty" or lower == "xterm-kitty" then
    return "kitty"
  end
  if lower == "ghostty" or lower == "xterm-ghostty" then
    return "ghostty"
  end
  if lower == "wezterm" then
    return "wezterm"
  end
  if lower == "alacritty" or lower == "alacritty-direct" then
    return "alacritty"
  end
  if lower == "windows terminal" or lower == "windows-terminal" or lower == "wt" then
    return "windows terminal"
  end
  if lower == "iterm" or lower == "iterm.app" or lower == "iterm2" then
    return "iterm"
  end

  return nil
end

---Detect native Linux terminals running inside WSLg (direct Linux PTY, not ConPTY).
---@return string|nil
local function detect_wslg_native_terminal()
  local term = vim.env.TERM
  if
    term == "kitty"
    or term == "xterm-kitty"
    or is_non_empty(vim.env.KITTY_PID)
    or is_non_empty(vim.env.KITTY_WINDOW_ID)
  then
    return "kitty"
  end

  if term == "xterm-ghostty" or term == "ghostty" or is_non_empty(vim.env.GHOSTTY_RESOURCES_DIR) then
    return "ghostty"
  end

  if
    term == "alacritty"
    or term == "alacritty-direct"
    or is_non_empty(vim.env.ALACRITTY_SOCKET)
    or is_non_empty(vim.env.ALACRITTY_WINDOW_ID)
  then
    return "alacritty"
  end

  if term == "wezterm" or is_posix_path(vim.env.WEZTERM_UNIX_SOCKET) or is_posix_path(vim.env.WEZTERM_EXECUTABLE) then
    return "wezterm"
  end

  return nil
end

---Detect the active terminal emulator when running in a CUI client.
---Prioritizes TERM and native runtime variables over inherited host-terminal hints.
---@return string
local function detect_terminal()
  -- 1. TERM reflects the innermost PTY most directly (avoids stale inherited env
  --    when launching e.g. WSLg kitty/ghostty/alacritty from Windows Terminal).
  local by_term = normalize_terminal_name(vim.env.TERM)
  if by_term then
    return by_term
  end

  -- 2. Terminal-specific runtime environment variables (also survives inside tmux).
  if is_non_empty(vim.env.KITTY_WINDOW_ID) or is_non_empty(vim.env.KITTY_PID) then
    return "kitty"
  end

  if is_non_empty(vim.env.GHOSTTY_RESOURCES_DIR) then
    return "ghostty"
  end

  if is_non_empty(vim.env.ALACRITTY_SOCKET) or is_non_empty(vim.env.ALACRITTY_WINDOW_ID) then
    return "alacritty"
  end

  if
    is_non_empty(vim.env.WEZTERM_UNIX_SOCKET)
    or is_non_empty(vim.env.WEZTERM_PANE)
    or is_non_empty(vim.env.WEZTERM_EXECUTABLE)
  then
    return "wezterm"
  end

  if is_non_empty(vim.env.ITERM_SESSION_ID) then
    return "iterm"
  end

  -- 3. TERM_PROGRAM and explicit WSLENV-forwarded host terminal hints.
  local by_term_program = normalize_terminal_name(vim.env.TERM_PROGRAM)
  if by_term_program then
    return by_term_program
  end

  local by_wsl_host = normalize_terminal_name(vim.env.WSL_HOST_TERM)
  if by_wsl_host then
    return by_wsl_host
  end

  -- 4. Windows Terminal (works on both native Windows and WSL via WSLENV WT_SESSION).
  if (os_util.is_windows() or os_util.is_wsl()) and is_non_empty(vim.env.WT_SESSION) then
    return "windows terminal"
  end

  return "default"
end

M.is_neovide = function()
  return vim.g.neovide ~= nil or get_attached_gui_name() == "neovide"
end

M.is_neovim_qt = function()
  local ui_name = get_attached_gui_name()
  return vim.g.nvim_qt ~= nil
    or vim.g.GuiLoaded ~= nil
    or vim.env.NVIM_QT_RUNNING == "1"
    or ui_name == "nvim-qt"
    or ui_name == "neovim-qt"
end

M.is_goneovim = function()
  return vim.g.goneovim ~= nil or get_attached_gui_name() == "goneovim"
end

M.is_fvim = function()
  return vim.g.fvim_loaded ~= nil or get_attached_gui_name() == "fvim"
end

M.is_gui_client = function()
  return M.is_neovide()
    or M.is_neovim_qt()
    or M.is_goneovim()
    or M.is_fvim()
    or vim.fn.has "gui_running" == 1
    or get_attached_gui_name() ~= nil
end

M.is_cui_client = function()
  return not M.is_gui_client()
end

M.is_kitty = function()
  return M.is_cui_client() and detect_terminal() == "kitty"
end

M.is_wezterm = function()
  return M.is_cui_client() and detect_terminal() == "wezterm"
end

M.is_ghostty = function()
  return M.is_cui_client() and detect_terminal() == "ghostty"
end

M.is_alacritty = function()
  return M.is_cui_client() and detect_terminal() == "alacritty"
end

M.is_windows_terminal = function()
  return M.is_cui_client() and detect_terminal() == "windows terminal"
end

M.is_iterm = function()
  return M.is_cui_client() and detect_terminal() == "iterm"
end

M.is_ssh = function()
  return is_non_empty(vim.env.SSH_TTY) or is_non_empty(vim.env.SSH_CONNECTION) or is_non_empty(vim.env.SSH_CLIENT)
end

M.is_tmux = function()
  return is_non_empty(vim.env.TMUX)
end

M.is_zellij = function()
  return is_non_empty(vim.env.ZELLIJ) or is_non_empty(vim.env.ZELLIJ_SESSION_NAME)
end

---Returns true when running inside WSL through a Windows-side terminal via wsl.exe / ConPTY
---(e.g. Windows Terminal, Windows WezTerm, Windows Alacritty) rather than a WSLg Linux terminal.
M.is_wsl_conpty = function()
  if not os_util.is_wsl() or M.is_gui_client() or M.is_ssh() then
    return false
  end

  if detect_wslg_native_terminal() ~= nil then
    return false
  end

  if
    is_non_empty(vim.env.WT_SESSION)
    or is_non_empty(vim.env.WSL_HOST_TERM)
    or is_windows_path(vim.env.WEZTERM_EXECUTABLE)
    or is_windows_path(vim.env.WEZTERM_UNIX_SOCKET)
  then
    return true
  end

  -- Fallback: WSL session without SSH, GUI, or any WSLg native terminal marker
  -- is typically attached through wsl.exe / ConPTY.
  return true
end

M.get_client = function()
  if M.is_gui_client() then
    if M.is_neovide() then
      return "neovide"
    end

    if M.is_neovim_qt() then
      return "neovim-qt"
    end

    if M.is_goneovim() then
      return "goneovim"
    end

    if M.is_fvim() then
      return "fvim"
    end

    return get_attached_gui_name() or "gui"
  end

  return detect_terminal()
end

---Full Kitty Graphics Protocol support (Kitty / Ghostty on native PTY, not ConPTY/Zellij/GUI).
M.supports_kitty_graphics = function()
  if M.is_gui_client() or M.is_wsl_conpty() or M.is_zellij() then
    return false
  end

  return M.is_kitty() or M.is_ghostty()
end

---Image preview protocol support for plugins such as image.nvim / diagram.nvim.
M.supports_image_protocol = function()
  if M.is_gui_client() or M.is_wsl_conpty() or M.is_zellij() then
    return false
  end

  return M.is_kitty() or M.is_ghostty() or M.is_wezterm()
end

M.has_native_smooth_scroll = function()
  return M.is_neovide() or M.is_goneovim() or M.is_fvim()
end

M.has_native_cursor_animation = function()
  return M.is_neovide() or M.is_goneovim() or M.is_fvim() or M.is_kitty()
end

M.supports_truecolor = function()
  if M.is_gui_client() or #vim.api.nvim_list_uis() == 0 then
    return true
  end

  if vim.env.TERM_PROGRAM == "Apple_Terminal" then
    return false
  end

  local term = vim.env.TERM
  if term == "linux" or term == "dumb" then
    return false
  end

  return true
end

return M
