local M = {}

function M.apply_to_config(config, wezterm)
  config.font = wezterm.font_with_fallback {
    "Fira Code Nerd Font",
    "Sarasa Gothic Mono",
  }
  config.font_size = 10.0

  -- When running Windows-side WezTerm and launching WSL via wsl.exe / wsl_domains,
  -- forward terminal identity through WSLENV so Neovim inside WSL can detect WezTerm
  -- while still recognizing the ConPTY transport.
  if wezterm.target_triple:find "windows" then
    local existing_wslenv = os.getenv "WSLENV"
    local forward = "TERM_PROGRAM/u:WSL_HOST_TERM/u"
    config.set_environment_variables = {
      WSL_HOST_TERM = "wezterm",
      WSLENV = (existing_wslenv and existing_wslenv ~= "") and (existing_wslenv .. ":" .. forward) or forward,
    }
  end
end

return M
