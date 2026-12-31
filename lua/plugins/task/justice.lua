---@type LazyPluginSpec
local M = {
  "chrisgrieser/nvim-justice",
  dependencies = {
    "folke/snacks.nvim",
  },
  cmd = "Justice",
}

local JUST_ICON = "󰖷"
local JUST_SPINNER_PATTERN = "growVertical"
local LIVE_PREVIEW_LINES = 6
local LIVE_PREVIEW_WIDTH = 100
local LIVE_INITIAL_DELAY_MS = 150
local LIVE_REFRESH_MS = 120

local run_seq = 0

---@param text string?
---@return string
local function strip_ansi(text)
  if type(text) ~= "string" then
    return ""
  end
  -- Strip OSC sequences (hyperlinks/titles), CSI sequences (SGR colors/cursor),
  -- charset selection escapes, and carriage returns.
  text = text:gsub("\27%][^\7\27]*\7", "")
  text = text:gsub("\27%][^\7\27]*\27\\", "")
  text = text:gsub("\27%[[0-9:;<=>?]*[ -/]*[@-~]", "")
  text = text:gsub("\27[%(%)%*%+][0-9A-Za-z]", "")
  text = text:gsub("\r\n", "\n"):gsub("\r", "\n")
  return text
end

---@param text string
---@param max_chars integer
---@return string
local function truncate_line(text, max_chars)
  if vim.fn.strchars(text) > max_chars then
    return vim.fn.strcharpart(text, 0, max_chars - 1) .. "…"
  end
  return text
end

---@param elapsed_sec number
---@return string
local function format_duration(elapsed_sec)
  if elapsed_sec < 60 then
    return ("%.1fs"):format(elapsed_sec)
  end
  local mins = math.floor(elapsed_sec / 60)
  local secs = math.floor(elapsed_sec % 60)
  return ("%dm%02ds"):format(mins, secs)
end

---@return fun(msg: string, level?: integer|string, opts?: table): table?
local function get_nvim_notify()
  if #vim.api.nvim_list_uis() == 0 then
    return nil
  end
  local ok, notify = pcall(require, "notify")
  if ok and notify then
    return notify
  end
  return nil
end

M.opts = {}

M.config = function(_, opts)
  -- Patch `justice.utils.replaceNotif` BEFORE loading `justice` / `justice.actions`
  -- / `justice.ui` / `justice.recipes`, because those modules capture `replaceNotif`
  -- as an upvalue at `require()` time.
  -- Upstream defaults to TRACE + `timeout = false` assuming `snacks.notifier`,
  -- which causes `noice.nvim` + `nvim-notify` to drop `showRecipe`/`showVariables`
  -- and running messages silently. Route them through `vim.notify` at >= INFO.
  local justice_utils = require "justice.utils"
  local justice_config = require "justice.config"

  justice_utils.replaceNotif = function(msg, level, notif_opts)
    msg = vim.trim(strip_ansi(msg or ""))
    if msg == "" then
      return
    end

    local resolved_level = vim.log.levels[(level or "info"):upper()] or vim.log.levels.INFO
    if resolved_level < vim.log.levels.INFO then
      resolved_level = vim.log.levels.INFO
    end

    local final_opts = vim.tbl_extend("force", {}, notif_opts or {})
    final_opts.id = nil
    if final_opts.timeout == false then
      final_opts.timeout = nil
    end
    final_opts.icon = final_opts.icon or (justice_config.config.window.icons.just or JUST_ICON)
    final_opts.title = final_opts.title and ("Just: " .. final_opts.title) or "Just"
    vim.notify(msg, resolved_level, final_opts)
  end

  require("justice").setup(opts)

  local justice_actions = require "justice.actions"
  local task_progress = require "util.task_progress"

  local orig_run_recipe = justice_actions.runRecipe

  justice_actions.runRecipe = function(recipe)
    -- Interactive terminal recipes keep upstream's split terminal unchanged.
    if recipe.mode == "terminal" then
      return orig_run_recipe(recipe)
    end

    vim.cmd "silent! update"

    if recipe.mode == "quickfix" then
      vim.api.nvim_exec_autocmds("QuickFixCmdPre", {})
    end

    run_seq = run_seq + 1
    local icon = justice_config.config.window.icons.just or JUST_ICON
    local title = "Just: " .. recipe.name
    local task_key = ("justice:%d:%s"):format(run_seq, recipe.name)
    local started_hr = vim.uv.hrtime()

    task_progress.start(task_key, {
      icon = icon,
      label = title,
      pattern = JUST_SPINNER_PATTERN,
    })

    local chunks = {}
    local recent_lines = {}
    local total_lines = 0
    local partial_lines = { stdout = "", stderr = "" }
    local finished = false

    local nvim_notify = get_nvim_notify()
    local live_state = "idle" -- "idle" | "opening" | "open" | "closed"
    local live_record = nil
    local live_win = nil
    local live_timer = nil

    local function stop_live_timer()
      if live_timer then
        if not live_timer:is_closing() then
          live_timer:stop()
          live_timer:close()
        end
        live_timer = nil
      end
    end

    local function close_live_toast()
      if live_state == "open" and nvim_notify and live_record and live_win and vim.api.nvim_win_is_valid(live_win) then
        live_state = "closed"
        pcall(nvim_notify, "", vim.log.levels.INFO, {
          replace = live_record,
          timeout = 1,
          animate = false,
          hide_from_history = true,
        })
        live_record = nil
        live_win = nil
      else
        live_state = "closed"
      end
    end

    local function build_live_body()
      local elapsed = math.floor((vim.uv.hrtime() - started_hr) / 1e9)
      if #recent_lines == 0 then
        return elapsed >= 1 and ("Running… (%ds)"):format(elapsed) or "Running…"
      end

      local body = {}
      if total_lines > #recent_lines then
        table.insert(body, ("… (%d lines)"):format(total_lines))
      end
      for _, line in ipairs(recent_lines) do
        table.insert(body, line)
      end
      return table.concat(body, "\n")
    end

    local function render_live_toast()
      if finished or not nvim_notify or live_state == "closed" or live_state == "opening" then
        return
      end

      local frame = task_progress.frame(task_key)
      local live_icon = frame ~= "" and frame or icon
      local body = build_live_body()

      if live_state == "idle" then
        live_state = "opening"
        local ok_open, rec = pcall(nvim_notify, body, vim.log.levels.INFO, {
          title = title,
          icon = live_icon,
          timeout = false,
          hide_from_history = true,
          on_open = function(win)
            live_win = win
            live_state = "open"
            if finished then
              close_live_toast()
            end
          end,
          on_close = function()
            live_win = nil
            live_state = "closed"
          end,
        })
        if ok_open and rec then
          live_record = rec
        else
          live_state = "closed"
        end
        return
      end

      if live_state == "open" then
        if live_record and live_win and vim.api.nvim_win_is_valid(live_win) then
          local ok_rep, rec = pcall(nvim_notify, body, vim.log.levels.INFO, {
            title = title,
            icon = live_icon,
            timeout = false,
            hide_from_history = true,
            replace = live_record,
          })
          if ok_rep and rec then
            live_record = rec
          end
        else
          live_win = nil
          live_state = "closed"
        end
      end
    end

    local function push_line(raw_line)
      local trimmed = vim.trim(raw_line)
      if trimmed == "" then
        return
      end
      total_lines = total_lines + 1
      table.insert(recent_lines, truncate_line(trimmed, LIVE_PREVIEW_WIDTH))
      if #recent_lines > LIVE_PREVIEW_LINES then
        table.remove(recent_lines, 1)
      end
    end

    local function make_stream_handler(stream)
      return vim.schedule_wrap(function(_, data)
        if not data or data == "" then
          return
        end
        table.insert(chunks, data)
        local cleaned = strip_ansi(data)
        local combined = partial_lines[stream] .. cleaned
        local parts = vim.split(combined, "\n", { plain = true })
        partial_lines[stream] = table.remove(parts) or ""
        for _, line in ipairs(parts) do
          push_line(line)
        end
      end)
    end

    if nvim_notify then
      live_timer = vim.uv.new_timer()
      if live_timer then
        live_timer:start(
          LIVE_INITIAL_DELAY_MS,
          LIVE_REFRESH_MS,
          vim.schedule_wrap(function()
            render_live_toast()
          end)
        )
      end
    end

    local function finalize(out, spawn_err)
      if finished then
        return
      end
      finished = true
      stop_live_timer()
      task_progress.stop(task_key)
      close_live_toast()

      if spawn_err then
        vim.notify("Failed to start recipe: " .. tostring(spawn_err), vim.log.levels.ERROR, {
          title = title,
          icon = icon,
        })
        return
      end

      vim.cmd.checktime()

      local elapsed = format_duration((vim.uv.hrtime() - started_hr) / 1e9)
      local raw_output = #chunks > 0 and table.concat(chunks) or ((out.stdout or "") .. (out.stderr or ""))
      local cleaned_output = vim.trim(strip_ansi(raw_output))
      local code = out and out.code or 1
      local level = code == 0 and vim.log.levels.INFO or vim.log.levels.ERROR

      if recipe.mode == "quickfix" then
        local efm = vim.bo.efm ~= "" and vim.bo.efm or vim.o.efm
        local lines = cleaned_output ~= "" and vim.split(cleaned_output, "\n", { plain = true }) or {}
        vim.fn.setqflist({}, " ", {
          title = "just " .. recipe.name,
          lines = lines,
          efm = efm,
        })
        vim.api.nvim_exec_autocmds("QuickFixCmdPost", {})
        local msg = ("%d lines added to quickfix (%s, exit %d)"):format(#lines, elapsed, code)
        vim.notify(msg, level, { title = title, icon = icon })
        return
      end

      local final_msg
      if cleaned_output ~= "" then
        if code == 0 then
          final_msg = cleaned_output
        else
          final_msg = cleaned_output .. ("\n\n[exit %d in %s]"):format(code, elapsed)
        end
      elseif code == 0 then
        final_msg = ("Completed (%s)"):format(elapsed)
      else
        final_msg = ("Failed with exit code %d (%s)"):format(code, elapsed)
      end

      vim.notify(final_msg, level, { title = title, icon = icon })
    end

    local ok_sys, sys_err = pcall(
      vim.system,
      recipe:getRunArgs(),
      {
        text = true,
        stdout = make_stream_handler "stdout",
        stderr = make_stream_handler "stderr",
      },
      vim.schedule_wrap(function(out)
        finalize(out, nil)
      end)
    )

    if not ok_sys then
      finalize(nil, sys_err)
    end
  end
end

return M
