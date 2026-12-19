local M = {}

function M.apply_to_config(config, wezterm)
  config.font = wezterm.font_with_fallback {
    "Agave Nerd Font",
    "Sarasa Gothic SC",
  }
  config.font_size = 14.0
  config.native_macos_fullscreen_mode = true
  config.send_composed_key_when_left_alt_is_pressed = false
  config.send_composed_key_when_right_alt_is_pressed = true
end

return M
