local M = {}

local os_util = require "util.os"

---@param path string
---@return boolean
local function is_executable_file(path)
  if type(path) ~= "string" or path == "" then
    return false
  end
  return vim.fn.executable(path) == 1
end

---@return string|nil browser_bin
---@return boolean is_windows_exe
local function find_chromium_binary()
  if os_util.is_macos() then
    local mac_candidates = {
      "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",
      "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge",
      "/Applications/Chromium.app/Contents/MacOS/Chromium",
      "/Applications/Brave Browser.app/Contents/MacOS/Brave Browser",
    }
    for _, bin in ipairs(mac_candidates) do
      if is_executable_file(bin) then
        return bin, false
      end
    end
  elseif os_util.is_windows() then
    local win_candidates = {
      "msedge.exe",
      "chrome.exe",
      "brave.exe",
      [[C:\Program Files\Google\Chrome\Application\chrome.exe]],
      [[C:\Program Files (x86)\Google\Chrome\Application\chrome.exe]],
      [[C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe]],
      [[C:\Program Files\Microsoft\Edge\Application\msedge.exe]],
    }
    for _, bin in ipairs(win_candidates) do
      if is_executable_file(bin) then
        return bin, true
      end
    end
  else
    -- Native Linux and WSLg Linux browsers first
    local linux_candidates = {
      "chromium",
      "chromium-browser",
      "google-chrome",
      "google-chrome-stable",
      "microsoft-edge",
      "microsoft-edge-stable",
      "brave-browser",
      "brave",
    }
    for _, bin in ipairs(linux_candidates) do
      if is_executable_file(bin) then
        return bin, false
      end
    end

    -- In WSL, fall back to Windows-side Chrome / Edge via interop.
    if os_util.is_wsl() then
      local wsl_win_candidates = {
        "chrome.exe",
        "msedge.exe",
        "/mnt/c/Program Files/Google/Chrome/Application/chrome.exe",
        "/mnt/c/Program Files (x86)/Google/Chrome/Application/chrome.exe",
        "/mnt/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
        "/mnt/c/Program Files/Microsoft/Edge/Application/msedge.exe",
      }
      for _, bin in ipairs(wsl_win_candidates) do
        if is_executable_file(bin) then
          return bin, true
        end
      end
    end
  end

  return nil, false
end

---@param path string
---@return string
local function to_wsl_windows_path(path)
  local result = vim.system({ "wslpath", "-m", path }, { text = true }):wait()
  if result.code == 0 and result.stdout then
    return vim.trim(result.stdout)
  end
  return path
end

---@param path string
---@param is_windows_path boolean
---@return string
local function to_file_uri(path, is_windows_path)
  local normalized = path:gsub("\\", "/")
  local encoded = normalized:gsub("%%", "%%25"):gsub(" ", "%%20"):gsub("#", "%%23"):gsub("%?", "%%3F")
  if is_windows_path and not encoded:match "^/" then
    return "file:///" .. encoded
  end
  return "file://" .. encoded
end

---@param path string
local function open_pdf(path)
  local opener = os_util.open_cmd()
  if os_util.is_wsl() and opener:lower():match "explorer%.exe$" then
    vim.system({ "wslpath", "-w", path }, { text = true }, function(result)
      local target = (result.code == 0 and result.stdout and vim.trim(result.stdout) ~= "") and vim.trim(result.stdout)
        or path
      vim.system({ opener, target }, { detach = true })
    end)
    return
  end

  vim.system({ opener, path }, { detach = true })
end

---@param err string
local function notify_error(err)
  vim.schedule(function()
    vim.notify("MdToPdf: " .. err, vim.log.levels.ERROR)
  end)
end

---@param msg string
local function notify_info(msg)
  vim.schedule(function()
    vim.notify("MdToPdf: " .. msg, vim.log.levels.INFO)
  end)
end

---@param requested? "auto"|"typst"|"chrome"
---@return "typst"|"chrome"|nil backend
---@return string|nil err
local function resolve_backend(requested)
  local choice = (requested and requested ~= "") and requested:lower() or "auto"
  if choice ~= "auto" and choice ~= "typst" and choice ~= "chrome" then
    return nil, string.format("unknown backend %q (expected: auto, typst, chrome)", choice)
  end

  if choice == "typst" then
    if not is_executable_file "typst" then
      return nil, "`typst` executable not found in PATH"
    end
    return "typst", nil
  end

  if choice == "chrome" then
    local browser = find_chromium_binary()
    if not browser then
      return nil, "no Chromium/Chrome/Edge browser found for headless PDF printing"
    end
    return "chrome", nil
  end

  if is_executable_file "typst" then
    return "typst", nil
  end

  if find_chromium_binary() then
    return "chrome", nil
  end

  return nil, "neither `typst` nor a Chromium/Chrome/Edge browser was found"
end

---@param src_path string
---@param out_path string
---@param src_dir string
---@param should_open boolean
---@param on_done? fun(ok: boolean, err?: string)
local function export_with_typst(src_path, out_path, src_dir, should_open, on_done)
  local template = vim.fn.stdpath "config" .. "/templates/md-pdf/typst.typ"
  local out_name = vim.fn.fnamemodify(out_path, ":t")
  local cmd = {
    "pandoc",
    src_path,
    "--from=gfm+tex_math_dollars+yaml_metadata_block+footnotes",
    "--pdf-engine=typst",
    "--template=" .. template,
    "--resource-path=" .. src_dir,
    "-o",
    out_path,
  }

  vim.system(cmd, { cwd = src_dir, text = true }, function(result)
    if result.code ~= 0 then
      local details = vim.trim((result.stderr or "") .. "\n" .. (result.stdout or ""))
      notify_error("typst export failed:\n" .. (details ~= "" and details or ("exit code " .. result.code)))
      if on_done then
        vim.schedule(function()
          on_done(false, details)
        end)
      end
      return
    end

    notify_info("exported (typst): " .. out_name)
    if should_open then
      vim.schedule(function()
        open_pdf(out_path)
      end)
    end
    if on_done then
      vim.schedule(function()
        on_done(true)
      end)
    end
  end)
end

---@param src_path string
---@param out_path string
---@param src_dir string
---@param should_open boolean
---@param on_done? fun(ok: boolean, err?: string)
local function export_with_chrome(src_path, out_path, src_dir, should_open, on_done)
  local browser, browser_is_windows = find_chromium_binary()
  if not browser then
    local msg = "no Chromium/Chrome/Edge browser found"
    notify_error(msg)
    if on_done then
      on_done(false, msg)
    end
    return
  end

  local css = vim.fn.stdpath "config" .. "/templates/md-pdf/github-print.css"
  local tmp_html = vim.fn.tempname() .. ".html"
  local tmp_profile = vim.fn.tempname() .. "_chrome_profile"
  vim.fn.mkdir(tmp_profile, "p")
  local title = vim.fn.fnamemodify(src_path, ":t:r")
  local out_name = vim.fn.fnamemodify(out_path, ":t")

  local target_html = tmp_html
  local target_pdf = out_path
  local target_profile = tmp_profile
  if os_util.is_wsl() and browser_is_windows then
    target_html = to_wsl_windows_path(tmp_html)
    target_pdf = to_wsl_windows_path(out_path)
    target_profile = to_wsl_windows_path(tmp_profile)
  end
  local html_uri = to_file_uri(target_html, browser_is_windows)

  local function cleanup_temp()
    pcall(vim.uv.fs_unlink, tmp_html)
    vim.schedule(function()
      pcall(vim.fn.delete, tmp_profile, "rf")
    end)
  end

  local pandoc_cmd = {
    "pandoc",
    src_path,
    "--from=gfm+tex_math_dollars+yaml_metadata_block+footnotes",
    "--to=html5",
    "--standalone",
    "--embed-resources",
    "--mathml",
    "--css=" .. css,
    "--metadata=pagetitle:" .. title,
    "--resource-path=" .. src_dir,
    "-o",
    tmp_html,
  }

  vim.system(pandoc_cmd, { cwd = src_dir, text = true }, function(pandoc_res)
    if pandoc_res.code ~= 0 then
      cleanup_temp()
      local details = vim.trim((pandoc_res.stderr or "") .. "\n" .. (pandoc_res.stdout or ""))
      notify_error(
        "pandoc HTML conversion failed:\n" .. (details ~= "" and details or ("exit code " .. pandoc_res.code))
      )
      if on_done then
        vim.schedule(function()
          on_done(false, details)
        end)
      end
      return
    end

    local chrome_cmd = {
      browser,
      "--headless",
      "--disable-gpu",
      "--no-first-run",
      "--no-default-browser-check",
      "--user-data-dir=" .. target_profile,
      "--no-pdf-header-footer",
      "--print-to-pdf=" .. target_pdf,
      html_uri,
    }

    vim.system(chrome_cmd, { cwd = src_dir, text = true }, function(chrome_res)
      cleanup_temp()
      if chrome_res.code ~= 0 then
        local details = vim.trim((chrome_res.stderr or "") .. "\n" .. (chrome_res.stdout or ""))
        notify_error(
          "Chromium PDF export failed:\n" .. (details ~= "" and details or ("exit code " .. chrome_res.code))
        )
        if on_done then
          vim.schedule(function()
            on_done(false, details)
          end)
        end
        return
      end

      notify_info("exported (chrome): " .. out_name)
      if should_open then
        vim.schedule(function()
          open_pdf(out_path)
        end)
      end
      if on_done then
        vim.schedule(function()
          on_done(true)
        end)
      end
    end)
  end)
end

---@class MdToPdfOpts
---@field backend? "auto"|"typst"|"chrome"
---@field src_path? string
---@field out_path? string
---@field open? boolean
---@field on_done? fun(ok: boolean, err?: string)

---@param opts? MdToPdfOpts
function M.export(opts)
  opts = opts or {}

  if not is_executable_file "pandoc" then
    local msg = "`pandoc` executable not found in PATH"
    notify_error(msg)
    if opts.on_done then
      opts.on_done(false, msg)
    end
    return
  end

  local src_path = opts.src_path or vim.api.nvim_buf_get_name(0)
  if src_path == "" then
    local msg = "current buffer has no file path (save the file first)"
    notify_error(msg)
    if opts.on_done then
      opts.on_done(false, msg)
    end
    return
  end

  if opts.src_path == nil and vim.bo.modified then
    vim.cmd "silent write"
  end

  local backend, err = resolve_backend(opts.backend)
  if not backend then
    notify_error(err or "unable to select export backend")
    if opts.on_done then
      opts.on_done(false, err)
    end
    return
  end

  local src_dir = vim.fn.fnamemodify(src_path, ":p:h")
  local out_path = opts.out_path or (vim.fn.fnamemodify(src_path, ":p:r") .. ".pdf")
  local should_open = opts.open ~= false
  local task_progress = require "util.task_progress"
  local task_key = "md_pdf:" .. out_path

  task_progress.start(task_key, { icon = "", label = "PDF (" .. backend .. ")", pattern = "growHorizontal" })

  local function finish(ok, export_err)
    task_progress.stop(task_key)
    if opts.on_done then
      opts.on_done(ok, export_err)
    end
  end

  if backend == "typst" then
    export_with_typst(src_path, out_path, src_dir, should_open, finish)
  else
    export_with_chrome(src_path, out_path, src_dir, should_open, finish)
  end
end

function M.complete_backends(arg_lead)
  local backends = { "auto", "typst", "chrome" }
  return vim.tbl_filter(function(item)
    return item:find("^" .. vim.pesc(arg_lead or "")) ~= nil
  end, backends)
end

return M
