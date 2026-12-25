---@type LazyPluginSpec
local M = {
  "nvim-zh/colorful-winsep.nvim",
  dependencies = {
    "mawkler/modicator.nvim",
  },
  event = "WinNew",
  cmd = { "Winsep", "WinsepColorMode" },
}

local FLOW_STEPS = 36
local FLOW_HUE_RANGE = 14 -- subtle +/- degrees around the base CursorLineNr hue

local function int_to_rgb(color)
  return math.floor(color / 65536) % 256, math.floor(color / 256) % 256, color % 256
end

local function rgb_to_hex(r, g, b)
  r = math.max(0, math.min(255, math.floor(r + 0.5)))
  g = math.max(0, math.min(255, math.floor(g + 0.5)))
  b = math.max(0, math.min(255, math.floor(b + 0.5)))
  return string.format("#%02x%02x%02x", r, g, b)
end

local function rgb_to_hsv(r, g, b)
  local rn, gn, bn = r / 255, g / 255, b / 255
  local max = math.max(rn, gn, bn)
  local min = math.min(rn, gn, bn)
  local d = max - min
  local h = 0
  if d > 0 then
    if max == rn then
      h = 60 * (((gn - bn) / d) % 6)
    elseif max == gn then
      h = 60 * ((bn - rn) / d + 2)
    else
      h = 60 * ((rn - gn) / d + 4)
    end
  end
  local s = max == 0 and 0 or (d / max)
  return h, s, max
end

local function hsv_to_rgb(h, s, v)
  h = h % 360
  local c = v * s
  local x = c * (1 - math.abs((h / 60) % 2 - 1))
  local m = v - c
  local r1, g1, b1
  if h < 60 then
    r1, g1, b1 = c, x, 0
  elseif h < 120 then
    r1, g1, b1 = x, c, 0
  elseif h < 180 then
    r1, g1, b1 = 0, c, x
  elseif h < 240 then
    r1, g1, b1 = 0, x, c
  elseif h < 300 then
    r1, g1, b1 = x, 0, c
  else
    r1, g1, b1 = c, 0, x
  end
  return (r1 + m) * 255, (g1 + m) * 255, (b1 + m) * 255
end

local function blend_rgb(a, b, t)
  return a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
end

local function get_base_palette()
  local highlight = require "util.highlight"
  local base_fg = highlight.first({ "CursorLineNr", "Normal" }, "fg")
  local normal_hl = highlight.get "Normal" or {}
  return base_fg, normal_hl.bg
end

local function build_flow_colors(base_fg, bg_int)
  if not base_fg then
    return {}
  end

  local br, bg, bb = int_to_rgb(base_fg)
  local h, s, v = rgb_to_hsv(br, bg, bb)
  local is_chromatic = s >= 0.10

  local bg_rgb = bg_int and { int_to_rgb(bg_int) } or nil
  local is_light
  if bg_rgb then
    local luma = (0.299 * bg_rgb[1] + 0.587 * bg_rgb[2] + 0.114 * bg_rgb[3]) / 255
    is_light = luma > 0.5
  else
    is_light = vim.o.background == "light"
  end

  local trough_target = bg_rgb or (is_light and { 232, 232, 232 } or { 24, 24, 24 })
  local peak_target = is_light and { 0, 0, 0 } or { 255, 255, 255 }

  local flow = {}
  for i = 0, FLOW_STEPS - 1 do
    local angle = (2 * math.pi * i) / FLOW_STEPS
    local wave = math.sin(angle) -- -1 .. 1

    local r, g, b
    if is_chromatic then
      local shifted_h = h + FLOW_HUE_RANGE * wave
      r, g, b = hsv_to_rgb(shifted_h, s, v)
    else
      r, g, b = br, bg, bb
    end

    if wave >= 0 then
      r, g, b = blend_rgb({ r, g, b }, peak_target, 0.18 * wave)
    else
      r, g, b = blend_rgb({ r, g, b }, trough_target, 0.50 * -wave)
    end
    table.insert(flow, rgb_to_hex(r, g, b))
  end
  return flow
end

M.opts = {
  border = "rounded",
  highlight = function()
    vim.api.nvim_set_hl(0, "ColorfulWinSep", { link = "CursorLineNr" })
  end,
  excluded_ft = {
    "packer",
    "fzf",
    "mason",
    "NvimTree",
    "alpha",
    "snacks_dashboard",
    "checkhealth",
    "Outline",
    "toggleterm",
    "OverseerList",
    "OverseerForm",
    "qf",
    "help",
    "lazy",
    "noice",
    "notify",
    "trouble",
    "fugitive",
    "neogit",
    "atone",
    "undotree",
    "fzflua_backdrop",
    "dapui_breakpoints",
    "dapui_stacks",
    "dapui_scopes",
    "dapui_console",
    "dapui_watches",
  },
}

M.config = function(_, opts)
  local winsep = require "colorful-winsep"
  local view = require "colorful-winsep.view"
  local render = view.render

  view.render = function()
    if not winsep.enabled or vim.api.nvim_win_get_config(0).relative ~= "" then
      return
    end
    if vim.tbl_contains(opts.excluded_ft, vim.bo.filetype) then
      view.hide_all()
      return
    end
    render()
  end

  local marquee_ns_id = vim.api.nvim_create_namespace "colorful-winsep-marquee"
  local last_palette_key = nil

  local function is_flow_mode()
    return vim.g.colorful_winsep_color_mode ~= "static"
  end

  local function clear_flow()
    last_palette_key = nil
    if winsep.marquee_timer and not winsep.marquee_timer:is_closing() then
      winsep.marquee_timer:stop()
      winsep.marquee_timer:close()
      winsep.marquee_timer = nil
    end
    winsep.colors = {}
    for _, sep in pairs(view.separators or {}) do
      if sep.buffer and vim.api.nvim_buf_is_valid(sep.buffer) then
        vim.api.nvim_buf_clear_namespace(sep.buffer, marquee_ns_id, 0, -1)
      end
    end
    opts.highlight()
  end

  local function apply_color_mode(force)
    if not is_flow_mode() then
      clear_flow()
      return
    end

    local base_fg, bg_int = get_base_palette()
    local key = tostring(base_fg) .. ":" .. tostring(bg_int)
    if not force and key == last_palette_key and winsep.marquee_timer and not winsep.marquee_timer:is_closing() then
      return
    end

    local colors = build_flow_colors(base_fg, bg_int)
    if #colors <= 1 then
      clear_flow()
      return
    end

    last_palette_key = key
    -- Update highlight groups in place when the marquee timer is already running
    -- so ModeChanged (modicator.nvim) smoothly morphs the border without resetting offset
    if
      winsep.marquee_timer
      and not winsep.marquee_timer:is_closing()
      and winsep.colors
      and #winsep.colors == #colors
    then
      for i, c in ipairs(colors) do
        winsep.colors[i] = c
        vim.api.nvim_set_hl(0, "ColorfulWinSep_" .. i, { fg = c, bg = bg_int })
      end
    else
      winsep.set_colors(colors)
    end
  end

  if is_flow_mode() then
    local base_fg, bg_int = get_base_palette()
    opts.colors = build_flow_colors(base_fg, bg_int)
    if #opts.colors > 1 then
      last_palette_key = tostring(base_fg) .. ":" .. tostring(bg_int)
    end
  else
    opts.colors = {}
  end

  winsep.setup(opts)
  local events = { "WinEnter", "WinResized", "BufWinEnter" }
  vim.api.nvim_clear_autocmds { group = "colorful_winsep", event = events }
  vim.api.nvim_create_autocmd(events, {
    group = "colorful_winsep",
    callback = function()
      vim.schedule(view.render)
    end,
  })
  vim.api.nvim_clear_autocmds { group = "colorful_winsep", event = { "ColorScheme" } }
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = "colorful_winsep",
    callback = function()
      last_palette_key = nil
      vim.schedule(function()
        apply_color_mode(true)
      end)
    end,
  })
  vim.api.nvim_create_autocmd("ModeChanged", {
    group = "colorful_winsep",
    callback = function()
      if is_flow_mode() then
        vim.schedule(function()
          apply_color_mode(false)
        end)
      end
    end,
  })

  vim.api.nvim_create_user_command("WinsepColorMode", function(ctx)
    local mode = ctx.args
    if mode == "" or mode == "toggle" then
      mode = is_flow_mode() and "static" or "flow"
    elseif mode ~= "flow" and mode ~= "static" then
      vim.notify(
        "colorful-winsep: invalid mode '" .. mode .. "' (expected: flow | static | toggle)",
        vim.log.levels.WARN
      )
      return
    end
    vim.g.colorful_winsep_color_mode = mode
    apply_color_mode(true)
    vim.schedule(view.render)
    vim.notify("colorful-winsep: color mode -> " .. mode, vim.log.levels.INFO, { title = "colorful-winsep.nvim" })
  end, {
    nargs = "?",
    desc = "Switch colorful-winsep between flow (CursorLineNr color-range marquee) and static (CursorLineNr) mode",
    complete = function(arg)
      return vim.tbl_filter(function(item)
        return vim.startswith(item, arg)
      end, { "toggle", "flow", "static" })
    end,
  })

  vim.schedule(view.render)
end

return M
