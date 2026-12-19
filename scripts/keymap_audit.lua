local uv = vim.uv or vim.loop

if _G.__keymap_audit_state then
  return
end

local function normalize_path(path)
  return path:gsub("\\", "/")
end

local function script_path()
  local source = debug.getinfo(1, "S").source
  if source:sub(1, 1) == "@" then
    return source:sub(2)
  end
  error "Unable to determine script path"
end

local SCRIPT = normalize_path(script_path())
local ROOT = normalize_path(vim.fn.fnamemodify(SCRIPT, ":p:h:h"))
local LUA_PATHS = table.concat({
  ROOT .. "/lua/?.lua",
  ROOT .. "/lua/?/init.lua",
}, ";") .. ";"

if not package.path:find(LUA_PATHS, 1, true) then
  package.path = LUA_PATHS .. package.path
end

vim.opt.runtimepath:prepend(ROOT)
vim.fn.chdir(ROOT)

local state = {
  records = {},
  sequence = 0,
}

_G.__keymap_audit_state = state

local function relpath(path)
  if not path or path == "" then
    return "<unknown>"
  end

  local normalized = normalize_path(path)
  if normalized == SCRIPT then
    return "scripts/keymap_audit.lua"
  end

  local prefix = ROOT .. "/"
  if normalized:sub(1, #prefix) == prefix then
    return normalized:sub(#prefix + 1)
  end

  return normalized
end

local function dedupe(items)
  local seen = {}
  local result = {}
  for _, item in ipairs(items) do
    if item ~= nil and item ~= "" and not seen[item] then
      seen[item] = true
      result[#result + 1] = item
    end
  end
  return result
end

local function normalize_modes(mode)
  local modes = {}

  local function push(value)
    if type(value) ~= "string" then
      return
    end

    if value == "" then
      vim.list_extend(modes, { "n", "v", "o" })
      return
    end

    if value == "!" then
      vim.list_extend(modes, { "i", "c" })
      return
    end

    if #value == 1 then
      modes[#modes + 1] = value
      return
    end

    for index = 1, #value do
      modes[#modes + 1] = value:sub(index, index)
    end
  end

  if type(mode) == "table" then
    for _, item in ipairs(mode) do
      push(item)
    end
  else
    push(mode)
  end

  return dedupe(modes)
end

local function rhs_summary(rhs)
  local rhs_type = type(rhs)
  if rhs_type == "string" then
    local compact = rhs:gsub("%s+", " ")
    if #compact > 96 then
      return compact:sub(1, 93) .. "..."
    end
    return compact
  end

  if rhs_type == "function" then
    return "<lua function>"
  end

  return "<" .. rhs_type .. ">"
end

local DATA_DIR = normalize_path(vim.fn.stdpath "data")
local VIMRUNTIME = normalize_path(vim.env.VIMRUNTIME or "")

local function is_external_path(path)
  if path == "" or path:sub(1, 1) == "[" or path == "=[C]" then
    return true
  end
  if DATA_DIR ~= "" and path:sub(1, #DATA_DIR) == DATA_DIR then
    return true
  end
  if VIMRUNTIME ~= "" and path:sub(1, #VIMRUNTIME) == VIMRUNTIME then
    return true
  end
  return false
end

local function first_repo_frame()
  local fallback

  for level = 3, 24 do
    local info = debug.getinfo(level, "Sln")
    if not info then
      break
    end

    local source = info.source
    if type(source) == "string" and source:sub(1, 1) == "@" then
      source = source:sub(2)
    end

    local relative = relpath(source)
    if relative ~= "scripts/keymap_audit.lua" then
      fallback = fallback or { source = relative, line = info.currentline or 0 }
      if relative:match "^lua/" or relative:match "^init%.lua$" then
        return relative, info.currentline or 0
      end
      if not is_external_path(relative) then
        return relative, info.currentline or 0
      end
    end
  end

  if fallback then
    return fallback.source, fallback.line
  end

  return "<unknown>", 0
end

local original_keymap_set = vim.keymap.set

local function called_from_vim_keymap()
  for level = 3, 8 do
    local info = debug.getinfo(level, "fS")
    if not info then
      break
    end

    if info.func == original_keymap_set then
      return true
    end

    local source = info.source
    if type(source) == "string" then
      if source:sub(1, 1) == "@" then
        source = source:sub(2)
      end

      local relative = relpath(source)
      if relative:find("vim/keymap", 1, true) or relative:find("vim/_editor", 1, true) then
        return true
      end
    end
  end

  return false
end

local function push_record(kind, mode, lhs, rhs, opts, extra)
  if type(lhs) ~= "string" or lhs == "" then
    return
  end

  local source, line = first_repo_frame()
  local desc = type(opts) == "table" and opts.desc or nil
  local buffer = extra and extra.buffer or (type(opts) == "table" and opts.buffer) or nil

  for _, normalized_mode in ipairs(normalize_modes(mode)) do
    state.sequence = state.sequence + 1
    state.records[#state.records + 1] = {
      seq = state.sequence,
      kind = kind,
      mode = normalized_mode,
      lhs = lhs,
      rhs = rhs_summary(rhs),
      desc = desc,
      buffer = buffer,
      source = source,
      line = line,
    }
  end
end

vim.keymap.set = function(mode, lhs, rhs, opts)
  push_record("vim.keymap.set", mode, lhs, rhs, opts)
  return original_keymap_set(mode, lhs, rhs, opts)
end

local original_nvim_set_keymap = vim.api.nvim_set_keymap
vim.api.nvim_set_keymap = function(mode, lhs, rhs, opts)
  if called_from_vim_keymap() then
    return original_nvim_set_keymap(mode, lhs, rhs, opts)
  end

  push_record("nvim_set_keymap", mode, lhs, rhs, opts)
  return original_nvim_set_keymap(mode, lhs, rhs, opts)
end

local original_nvim_buf_set_keymap = vim.api.nvim_buf_set_keymap
vim.api.nvim_buf_set_keymap = function(buffer, mode, lhs, rhs, opts)
  if called_from_vim_keymap() then
    return original_nvim_buf_set_keymap(buffer, mode, lhs, rhs, opts)
  end

  push_record("nvim_buf_set_keymap", mode, lhs, rhs, opts, { buffer = buffer })
  return original_nvim_buf_set_keymap(buffer, mode, lhs, rhs, opts)
end

local function read_file(path)
  local fd = uv.fs_open(path, "r", 438)
  if not fd then
    return nil
  end

  local stat = uv.fs_fstat(fd)
  if not stat then
    uv.fs_close(fd)
    return nil
  end

  local data = uv.fs_read(fd, stat.size, 0)
  uv.fs_close(fd)
  return data
end

local MAPPING_PATTERNS = {
  "vim%.keymap%.set",
  "nvim_set_keymap",
  "nvim_buf_set_keymap",
  "M%.keys%s*=",
  "wk%.add%s*{",
  "mappings%s*=",
  "keymaps%s*=",
  "keymap%s*=",
  "open_mapping%s*=",
  "toggle_option_prefix%s*=",
  "previous_option_prefix%s*=",
  "next_option_prefix%s*=",
  "status_dashboard%s*=",
  "fast_wrap%s*=",
}

local function file_may_define_keymaps(contents)
  for _, pattern in ipairs(MAPPING_PATTERNS) do
    if contents:find(pattern) then
      return true
    end
  end
  return false
end

local function discover_mapping_plugins()
  local files = vim.fn.globpath(ROOT .. "/lua/plugins", "**/*.lua", false, true)
  local plugins = {}

  for _, path in ipairs(files) do
    local contents = read_file(path)
    if contents and file_may_define_keymaps(contents) then
      local repo = contents:match 'local%s+M%s*=%s*{%s*"([^"]+)"'
      if repo then
        local name = repo:match "[^/]+$" or repo
        plugins[name] = true
      end
    end
  end

  return plugins
end

local function load_mapping_plugins()
  local ok_lazy, lazy = pcall(require, "lazy")
  local ok_cfg, cfg = pcall(require, "lazy.core.config")
  if not (ok_lazy and ok_cfg) then
    return
  end

  local candidates = discover_mapping_plugins()
  local plugin_names = {}

  for name in pairs(candidates) do
    if cfg.plugins[name] then
      plugin_names[#plugin_names + 1] = name
    end
  end

  table.sort(plugin_names)

  if #plugin_names == 0 then
    return
  end

  local ok, err = pcall(lazy.load, {
    plugins = plugin_names,
    wait = true,
  })
  if not ok then
    io.stderr:write("keymap audit: failed to load mapping plugins\n" .. tostring(err) .. "\n")
    vim.cmd "cquit 2"
  end
end

local function normalize_lhs_raw(lhs)
  if type(lhs) ~= "string" or lhs == "" then
    return ""
  end
  local ok, raw = pcall(vim.keycode, lhs)
  return ok and raw or lhs
end

local function logical_owner_key(record)
  if not record.desc or record.desc == "" then
    return nil
  end

  local scope = record.buffer and ("buffer:" .. tostring(record.buffer)) or "global"
  return table.concat({ scope, record.mode, normalize_lhs_raw(record.lhs), record.desc }, "\0")
end

local function record_score(record)
  local score = 0
  if record.source ~= "=[C]" and record.source ~= "lua/user/lazy.lua" then
    score = score + 2
  end
  if record.rhs ~= "<lua function>" then
    score = score + 1
  end
  return score
end

local function effective_records()
  local result = {}
  local owners = {}

  for _, record in ipairs(state.records) do
    local owner = logical_owner_key(record)
    if not owner then
      result[#result + 1] = record
    else
      local existing = owners[owner]
      if not existing then
        owners[owner] = {
          index = #result + 1,
          record = record,
        }
        result[#result + 1] = record
      elseif record_score(record) > record_score(existing.record) then
        owners[owner].record = record
        result[existing.index] = record
      end
    end
  end

  return result
end

local function entry_identity(mode, lhs, rhs, desc)
  return table.concat({ mode, normalize_lhs_raw(lhs), rhs or "", desc or "" }, "\0")
end

local function declared_registry_entries()
  local ok, registry = pcall(require, "user.keymap.registry")
  if not ok then
    return {}, { string.format("failed to load registry: %s", registry) }
  end

  local ok_entries, entries = pcall(registry.all_entries)
  if not ok_entries then
    return {}, { string.format("failed to collect registry entries: %s", entries) }
  end

  return entries, {}
end

local function declared_registry_index(entries)
  local index = {}

  for _, entry in ipairs(entries) do
    for _, mode in ipairs(normalize_modes(entry.mode)) do
      local rhs = rhs_summary(entry.rhs)
      local desc = entry.desc or ((type(entry.opts) == "table" and entry.opts.desc) or "")
      local id = entry_identity(mode, entry.lhs, rhs, desc)
      index[id] = index[id] or {}
      index[id][#index[id] + 1] = entry
    end
  end

  return index
end

local function registry_metadata_issues()
  local ok_builtin, builtin = pcall(require, "user.keymap.builtin")
  if not ok_builtin then
    return { string.format("failed to load builtin conflict table: %s", builtin) }
  end

  local entries, errors = declared_registry_entries()
  if #errors > 0 then
    return errors
  end

  local ok_reg, registry = pcall(require, "user.keymap.registry")
  if ok_reg then
    for _, item in ipairs(registry.which_key_entries()) do
      local lhs = item[1] or item.lhs
      local rhs = item[2] or item.rhs
      if item.group == nil and type(lhs) == "string" and lhs ~= "" and rhs ~= nil then
        entries[#entries + 1] = {
          mode = item.mode or "n",
          lhs = lhs,
          rhs = rhs,
          desc = item.desc,
          conflict = item.conflict,
          symbol = item.symbol,
          plugin = item.plugin or "which_key.lua",
          source_file = "lua/user/keymap/which_key.lua",
        }
      end
    end
  end

  local issues = {}
  local expected = builtin.all()

  local function has_conflict_annotation(entry)
    local conflict = type(entry.conflict) == "table" and entry.conflict or nil
    if not conflict then
      return false
    end

    return (type(conflict.builtin) == "string" and conflict.builtin ~= "")
      or (type(conflict.note) == "string" and conflict.note ~= "")
  end

  local function builtin_like_slot_reason(mode, lhs)
    if mode ~= "n" then
      return nil
    end

    local lowered = lhs:lower()
    if lowered:find "^<leader>" or lowered:find "^<localleader>" or lhs:find "^<Plug>" then
      return nil
    end

    if lhs:find "^<C%-w>" then
      return "normal-mode <C-w> family"
    end

    if lhs:find "^g[%a<]" then
      return "normal-mode g family"
    end

    if lhs:find "^z[%a<]" then
      return "normal-mode z family"
    end

    if lhs:find "^[A-Za-z]$" then
      return "normal-mode single-key slot"
    end

    if lhs:find "^<C%-%a>$" then
      return "normal-mode Ctrl-letter slot"
    end

    return nil
  end

  local function symbol_contract(mode, lhs)
    if mode ~= "n" then
      return nil
    end

    if lhs:find "^[%[%]][A-Za-z]$" then
      return {
        family = "bracket",
        namespace = lhs:sub(2, 2),
        direction = lhs:sub(1, 1) == "[" and "prev" or "next",
      }
    end

    if lhs:find "^[><=][A-Za-z]$" then
      return {
        family = "operator",
        namespace = lhs:sub(2, 2),
      }
    end

    return nil
  end

  local function symbol_metadata(entry)
    return type(entry.symbol) == "table" and entry.symbol or nil
  end

  local bracket_motion_pairs = {}

  for _, entry in ipairs(entries) do
    for _, mode in ipairs(normalize_modes(entry.mode)) do
      local expected_builtin = expected[builtin.key(mode, entry.lhs)]
      if expected_builtin then
        local actual = entry.conflict and entry.conflict.builtin or nil
        if actual == nil or actual == "" then
          issues[#issues + 1] = string.format(
            "%s %s in plugin %s is missing conflict.builtin metadata (expected: %s)",
            mode,
            entry.lhs,
            entry.plugin or "<unknown>",
            expected_builtin
          )
        elseif actual ~= expected_builtin then
          issues[#issues + 1] = string.format(
            "%s %s in plugin %s has conflict.builtin=%q but expected %q",
            mode,
            entry.lhs,
            entry.plugin or "<unknown>",
            actual,
            expected_builtin
          )
        end
      else
        local reason = builtin_like_slot_reason(mode, entry.lhs)
        if reason and not has_conflict_annotation(entry) then
          issues[#issues + 1] = string.format(
            "%s %s in plugin %s uses a builtin-like %s and must declare conflict.builtin or conflict.note",
            mode,
            entry.lhs,
            entry.plugin or "<unknown>",
            reason
          )
        end
      end

      local contract = symbol_contract(mode, entry.lhs)
      if contract then
        local symbol = symbol_metadata(entry)
        if not symbol then
          issues[#issues + 1] = string.format(
            "%s %s in plugin %s must declare symbol metadata for the %s family",
            mode,
            entry.lhs,
            entry.plugin or "<unknown>",
            contract.family
          )
        else
          if symbol.family ~= contract.family then
            issues[#issues + 1] = string.format(
              "%s %s in plugin %s has symbol.family=%q but expected %q",
              mode,
              entry.lhs,
              entry.plugin or "<unknown>",
              tostring(symbol.family),
              contract.family
            )
          end

          if symbol.namespace ~= contract.namespace then
            issues[#issues + 1] = string.format(
              "%s %s in plugin %s has symbol.namespace=%q but expected %q",
              mode,
              entry.lhs,
              entry.plugin or "<unknown>",
              tostring(symbol.namespace),
              contract.namespace
            )
          end

          if contract.family == "bracket" then
            if symbol.direction ~= contract.direction then
              issues[#issues + 1] = string.format(
                "%s %s in plugin %s has symbol.direction=%q but expected %q",
                mode,
                entry.lhs,
                entry.plugin or "<unknown>",
                tostring(symbol.direction),
                contract.direction
              )
            end

            if symbol.role ~= "motion" and symbol.role ~= "action" then
              issues[#issues + 1] = string.format(
                "%s %s in plugin %s must set symbol.role to %q or %q",
                mode,
                entry.lhs,
                entry.plugin or "<unknown>",
                "motion",
                "action"
              )
            elseif symbol.role == "motion" then
              if symbol.repeatable ~= true then
                issues[#issues + 1] = string.format(
                  "%s %s in plugin %s is a bracket motion and must set symbol.repeatable=true",
                  mode,
                  entry.lhs,
                  entry.plugin or "<unknown>"
                )
              end

              if symbol.repeat_engine ~= "demicolon" then
                issues[#issues + 1] = string.format(
                  "%s %s in plugin %s is a bracket motion and must set symbol.repeat_engine=%q",
                  mode,
                  entry.lhs,
                  entry.plugin or "<unknown>",
                  "demicolon"
                )
              end

              local pair_id = table.concat({ mode, contract.namespace }, "\0")
              bracket_motion_pairs[pair_id] = bracket_motion_pairs[pair_id]
                or {
                  mode = mode,
                  namespace = contract.namespace,
                  directions = {},
                }
              bracket_motion_pairs[pair_id].directions[contract.direction] = true
            elseif symbol.repeatable ~= false then
              issues[#issues + 1] = string.format(
                "%s %s in plugin %s is a bracket action and must set symbol.repeatable=false",
                mode,
                entry.lhs,
                entry.plugin or "<unknown>"
              )
            end
          elseif contract.family == "operator" then
            if symbol.role ~= "action" then
              issues[#issues + 1] = string.format(
                "%s %s in plugin %s is an operator-family entry and must set symbol.role=%q",
                mode,
                entry.lhs,
                entry.plugin or "<unknown>",
                "action"
              )
            end

            if symbol.repeatable ~= false then
              issues[#issues + 1] = string.format(
                "%s %s in plugin %s is an operator-family entry and must set symbol.repeatable=false",
                mode,
                entry.lhs,
                entry.plugin or "<unknown>"
              )
            end
          end
        end
      end
    end
  end

  for _, pair in pairs(bracket_motion_pairs) do
    if not pair.directions.prev or not pair.directions.next then
      issues[#issues + 1] = string.format(
        "%s [%s/%s] bracket motion namespace %s must define both prev and next mappings",
        pair.mode,
        "[",
        "]",
        pair.namespace
      )
    end
  end

  return issues
end

local function declared_record_location(record, registry_index)
  if not (record.source == "lua/user/keymap/registry.lua" or record.source == "=[C]") then
    return nil
  end

  local id = entry_identity(record.mode, record.lhs, record.rhs, record.desc)
  local matches = registry_index[id]
  if not matches or #matches == 0 then
    return nil
  end

  local entry = matches[1]
  local location = entry.source_file or "<registry>"
  if entry.plugin then
    location = string.format("%s [%s]", location, entry.plugin)
  end
  return location
end

local function record_has_conflict_annotation(record, registry_index)
  -- Only records from the registry can carry conflict annotations
  if not (record.source == "lua/user/keymap/registry.lua" or record.source == "=[C]") then
    return false
  end

  local id = entry_identity(record.mode, record.lhs, record.rhs, record.desc)
  local matches = registry_index[id]
  if not matches then
    return false
  end

  for _, entry in ipairs(matches) do
    local conflict = type(entry.conflict) == "table" and entry.conflict or nil
    if conflict then
      local has_builtin = type(conflict.builtin) == "string" and conflict.builtin ~= ""
      local has_note = type(conflict.note) == "string" and conflict.note ~= ""
      if has_builtin or has_note then
        return true
      end
    end
  end

  return false
end

local function is_repo_owned_record(record)
  if not record or type(record.source) ~= "string" then
    return false
  end
  if record.source == "lua/user/lazy.lua" or record.source == "=[C]" then
    return false
  end
  return record.source:match "^lua/" ~= nil or record.source:match "^init%.lua$" ~= nil
end

local function group_conflicts(registry_index)
  local grouped = {}

  for _, record in ipairs(effective_records()) do
    local scope = record.buffer and ("buffer:" .. tostring(record.buffer)) or "global"
    local raw_lhs = normalize_lhs_raw(record.lhs)
    local id = table.concat({ scope, record.mode, raw_lhs }, "\0")
    grouped[id] = grouped[id]
      or {
        scope = scope,
        mode = record.mode,
        lhs = record.lhs,
        records = {},
      }
    grouped[id].records[#grouped[id].records + 1] = record
  end

  local conflicts = {}
  for _, group in pairs(grouped) do
    if #group.records > 1 then
      -- Only suppress when a single repo-owned record carries an intentional
      -- conflict annotation overriding external/plugin/lazy-stub registrations.
      -- Never suppress when multiple distinct repo-owned registrations compete
      -- for the same (scope, mode, lhs).
      local repo_owners = {}
      local distinct_repo_owners = 0
      local has_intentional = false

      for _, record in ipairs(group.records) do
        if record_has_conflict_annotation(record, registry_index) then
          has_intentional = true
        end
        if is_repo_owned_record(record) then
          local owner_id = declared_record_location(record, registry_index)
            or string.format("%s:%d", record.source, record.line or 0)
          if not repo_owners[owner_id] then
            repo_owners[owner_id] = true
            distinct_repo_owners = distinct_repo_owners + 1
          end
        end
      end

      if not (has_intentional and distinct_repo_owners <= 1) then
        table.sort(group.records, function(left, right)
          return left.seq < right.seq
        end)
        conflicts[#conflicts + 1] = group
      end
    end
  end

  table.sort(conflicts, function(left, right)
    if left.scope ~= right.scope then
      return left.scope < right.scope
    end
    if left.mode ~= right.mode then
      return left.mode < right.mode
    end
    return left.lhs < right.lhs
  end)

  return conflicts
end

local function runtime_winner(mode, lhs)
  local map = vim.fn.maparg(lhs, mode, false, true)
  if type(map) ~= "table" or vim.tbl_isempty(map) then
    return nil
  end

  if map.desc and map.desc ~= "" then
    return map.desc
  end

  if map.rhs and map.rhs ~= "" then
    local compact = map.rhs:gsub("%s+", " ")
    if #compact > 96 then
      return compact:sub(1, 93) .. "..."
    end
    return compact
  end

  if map.callback then
    return "<lua function>"
  end

  return nil
end

local function format_record(record, registry_index)
  local location = declared_record_location(record, registry_index) or record.source
  if record.line and record.line > 0 then
    if location == record.source then
      location = string.format("%s:%d", record.source, record.line)
    end
  end

  local suffix = {}
  if record.desc and record.desc ~= "" then
    suffix[#suffix + 1] = "desc=" .. record.desc
  end
  if record.rhs and record.rhs ~= "" then
    suffix[#suffix + 1] = "rhs=" .. record.rhs
  end
  suffix[#suffix + 1] = "via=" .. record.kind

  return string.format("    - %s (%s)", location, table.concat(suffix, "; "))
end

local AUDIT_MODES = { "n", "x", "v", "o", "i", "s", "c", "t" }

local function strip_leader_prefix(lhs)
  if type(lhs) ~= "string" then
    return nil, nil
  end
  local lowered = lhs:lower()
  if lowered:sub(1, 8) == "<leader>" then
    local rest = lhs:sub(9)
    if rest:lower():sub(1, 8) == "<leader>" then
      return "<leader><leader>", rest:sub(9)
    end
    return "<leader>", rest
  end
  if lowered:sub(1, 13) == "<localleader>" then
    local rest = lhs:sub(14)
    if rest:lower():sub(1, 13) == "<localleader>" then
      return "<localleader><localleader>", rest:sub(14)
    end
    return "<localleader>", rest
  end
  return nil, nil
end

local function tokenize_key_sequence(seq)
  local tokens = {}
  local i = 1
  local len = #seq
  while i <= len do
    if seq:sub(i, i) == "<" then
      local close = seq:find(">", i + 1, true)
      if close then
        tokens[#tokens + 1] = seq:sub(i, close)
        i = close + 1
      else
        tokens[#tokens + 1] = seq:sub(i, i)
        i = i + 1
      end
    else
      tokens[#tokens + 1] = seq:sub(i, i)
      i = i + 1
    end
  end
  return tokens
end

local function extract_mnemonic_tokens(text)
  local tokens = {}
  if type(text) ~= "string" or text == "" then
    return tokens
  end

  local i = 1
  local len = #text
  while i <= len do
    if text:sub(i, i) == "[" then
      if text:sub(i + 1, i + 1) == "<" then
        local close = text:find(">]", i + 2, true)
        if close then
          tokens[#tokens + 1] = text:sub(i + 1, close)
          i = close + 2
        else
          i = i + 1
        end
      elseif i + 2 <= len and text:sub(i + 2, i + 2) == "]" then
        tokens[#tokens + 1] = text:sub(i + 1, i + 1)
        i = i + 3
      else
        i = i + 1
      end
    else
      i = i + 1
    end
  end
  return tokens
end

local function token_matches(expected, actual)
  if expected:sub(1, 1) == "<" and expected:sub(-1) == ">" then
    return expected:lower() == actual:lower()
  end
  return expected == actual
end

local function tokens_equal(expected, actual)
  if #expected ~= #actual then
    return false
  end
  for i = 1, #expected do
    if not token_matches(expected[i], actual[i]) then
      return false
    end
  end
  return true
end

local function format_token_list(tokens)
  local parts = {}
  for _, token in ipairs(tokens) do
    parts[#parts + 1] = "[" .. token .. "]"
  end
  return table.concat(parts, " ")
end

local function collect_mnemonic_warnings()
  local ok, registry = pcall(require, "user.keymap.registry")
  if not ok then
    return {}
  end

  local warnings = {}
  local declared_groups = {}
  local checked_prefixes = {}

  local function check_entry(lhs, label, is_group, source_label)
    local prefix, rest = strip_leader_prefix(lhs)
    if not prefix then
      return
    end

    if is_group then
      declared_groups[prefix .. rest] = true
    end

    if rest == "" then
      if type(label) ~= "string" or label == "" then
        warnings[#warnings + 1] = string.format("%s (%s): missing group/desc label", lhs, source_label)
      end
      return
    end

    local expected = tokenize_key_sequence(rest)
    if type(label) ~= "string" or label == "" then
      warnings[#warnings + 1] = string.format(
        "%s (%s): missing %s (expected %s)",
        lhs,
        source_label,
        is_group and "group" or "desc",
        format_token_list(expected)
      )
      return
    end

    local actual = extract_mnemonic_tokens(label)
    if not tokens_equal(expected, actual) then
      warnings[#warnings + 1] = string.format(
        "%s (%s): %s=%q expects %s, got %s",
        lhs,
        source_label,
        is_group and "group" or "desc",
        label,
        format_token_list(expected),
        #actual > 0 and format_token_list(actual) or "<none>"
      )
    end
  end

  local function record_needed_groups(lhs, source_label)
    local prefix, rest = strip_leader_prefix(lhs)
    if not prefix or rest == "" then
      return
    end
    local tokens = tokenize_key_sequence(rest)
    if #tokens <= 1 then
      return
    end
    local acc = prefix
    for i = 1, #tokens - 1 do
      acc = acc .. tokens[i]
      if not checked_prefixes[acc] then
        checked_prefixes[acc] = source_label
      end
    end
  end

  for _, item in ipairs(registry.which_key_entries()) do
    local lhs = item[1] or item.lhs
    if type(lhs) == "string" and lhs ~= "" then
      if item.group ~= nil then
        check_entry(lhs, item.group, true, "lua/user/keymap/which_key.lua")
      else
        check_entry(lhs, item.desc, false, "lua/user/keymap/which_key.lua")
        record_needed_groups(lhs, "lua/user/keymap/which_key.lua")
      end
    end
  end

  for _, entry in ipairs(registry.all_entries()) do
    local lhs = entry.lhs
    if type(lhs) == "string" and lhs ~= "" then
      local desc = entry.desc or (type(entry.opts) == "table" and entry.opts.desc or nil)
      local source_label = string.format("%s [%s]", entry.source_file or "<registry>", entry.plugin or "<unknown>")
      check_entry(lhs, desc, false, source_label)
      record_needed_groups(lhs, source_label)
    end
  end

  local missing_groups = {}
  for group_lhs, source_label in pairs(checked_prefixes) do
    if not declared_groups[group_lhs] then
      missing_groups[#missing_groups + 1] =
        string.format("%s: missing which-key group declaration (referenced by %s)", group_lhs, source_label)
    end
  end
  table.sort(missing_groups)
  vim.list_extend(warnings, missing_groups)

  return warnings
end

local function is_internal_lhs(lhs)
  if type(lhs) ~= "string" or lhs == "" then
    return true
  end
  local lowered = lhs:lower()
  if
    lowered:find("<plug>", 1, true)
    or lowered:find("<snr>", 1, true)
    or lowered:find("<sid>", 1, true)
    or lowered:find("mouse", 1, true)
    or lowered:find("scrollwheel", 1, true)
    or lowered:find("drag", 1, true)
    or lowered:find("release", 1, true)
  then
    return true
  end
  return false
end

local function recorded_global_index()
  local index = {}
  for _, record in ipairs(effective_records()) do
    if not record.buffer then
      local raw = normalize_lhs_raw(record.lhs)
      if raw ~= "" then
        local key = record.mode .. "\0" .. raw
        index[key] = record
      end
    end
  end
  return index
end

local function declared_buffer_entries_by_mode()
  local by_mode = {}
  local ok, registry = pcall(require, "user.keymap.registry")
  if not ok then
    return by_mode
  end

  for _, entry in ipairs(registry.buffer_entries()) do
    local raw = normalize_lhs_raw(entry.lhs)
    if raw ~= "" and not is_internal_lhs(entry.lhs) then
      for _, mode in ipairs(normalize_modes(entry.mode)) do
        by_mode[mode] = by_mode[mode] or {}
        by_mode[mode][#by_mode[mode] + 1] = {
          mode = mode,
          lhs = entry.lhs,
          raw = raw,
          desc = entry.desc or "",
          source = string.format("lua/user/keymap/buffer.lua [%s]", entry.plugin or "<buffer>"),
          intentional = type(entry.conflict) == "table"
            and type(entry.conflict.note) == "string"
            and entry.conflict.note ~= "",
        }
      end
    end
  end

  return by_mode
end

local function runtime_map_summary(map, recorded)
  local desc = (map.desc and map.desc ~= "" and map.desc)
    or (recorded and recorded.desc and recorded.desc ~= "" and recorded.desc)
    or (map.rhs and map.rhs ~= "" and map.rhs)
    or "<lua function>"
  local source = recorded and recorded.source or "<neovim/plugin default>"
  return string.format("%s (%s)", desc, source)
end

local function is_which_key_trigger(map, rec)
  local desc = (map and map.desc) or (rec and rec.desc) or ""
  return desc:find("which-key-trigger", 1, true) ~= nil
end

local function declared_which_key_actions_by_mode()
  local by_mode = {}
  local ok, registry = pcall(require, "user.keymap.registry")
  if not ok then
    return by_mode
  end

  for _, item in ipairs(registry.which_key_entries()) do
    local lhs = item[1] or item.lhs
    local rhs = item[2] or item.rhs
    if item.group == nil and type(lhs) == "string" and lhs ~= "" and rhs ~= nil and not is_internal_lhs(lhs) then
      local raw = normalize_lhs_raw(lhs)
      if raw ~= "" then
        for _, mode in ipairs(normalize_modes(item.mode or "n")) do
          by_mode[mode] = by_mode[mode] or {}
          by_mode[mode][#by_mode[mode] + 1] = {
            mode = mode,
            lhs = lhs,
            raw = raw,
            desc = item.desc or "",
            source = "lua/user/keymap/which_key.lua",
          }
        end
      end
    end
  end

  return by_mode
end

-- Normal-mode operators / mark prefixes that intentionally coexist with longer
-- doubled-operator or sub-command mappings (e.g. `y` + `ys`/`yo`, `gc` + `gcc`).
local INTENTIONAL_PREFIX_KEYS = {
  n = {
    y = true,
    ys = true,
    yS = true,
    gc = true,
    gb = true,
    ["g="] = true,
    gm = true,
    go = true,
    gs = true,
    m = true,
    dm = true,
  },
}

local function is_intentional_prefix(mode, lhs)
  local mode_map = INTENTIONAL_PREFIX_KEYS[mode]
  return mode_map ~= nil and mode_map[lhs] == true
end

local function collect_runtime_prefix_and_buffer_conflicts()
  local recorded = recorded_global_index()
  local buffer_by_mode = declared_buffer_entries_by_mode()
  local wk_by_mode = declared_which_key_actions_by_mode()
  local prefix_conflicts = {}
  local buffer_shadows = {}

  for _, mode in ipairs(AUDIT_MODES) do
    local entries = {}
    local seen = {}

    for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
      local lhs = map.lhs or ""
      local raw = normalize_lhs_raw(lhs)
      local rec = raw ~= "" and recorded[mode .. "\0" .. raw] or nil
      if not is_internal_lhs(lhs) and not is_which_key_trigger(map, rec) and raw ~= "" and not seen[raw] then
        seen[raw] = true
        entries[#entries + 1] = {
          scope = "global",
          mode = mode,
          lhs = lhs,
          raw = raw,
          from_repo = rec ~= nil,
          source = rec and rec.source or "<builtin/default>",
          summary = runtime_map_summary(map, rec),
        }
      end
    end

    for _, wk_entry in ipairs(wk_by_mode[mode] or {}) do
      if not seen[wk_entry.raw] then
        seen[wk_entry.raw] = true
        entries[#entries + 1] = {
          scope = "which-key",
          mode = mode,
          lhs = wk_entry.lhs,
          raw = wk_entry.raw,
          from_repo = true,
          source = wk_entry.source,
          summary = string.format("%s (%s)", wk_entry.desc, wk_entry.source),
        }
      end
    end

    for _, buf_entry in ipairs(buffer_by_mode[mode] or {}) do
      if seen[buf_entry.raw] then
        if not buf_entry.intentional then
          local global_entry
          for _, item in ipairs(entries) do
            if item.raw == buf_entry.raw then
              global_entry = item
              break
            end
          end
          if global_entry then
            buffer_shadows[#buffer_shadows + 1] = {
              mode = mode,
              lhs = buf_entry.lhs,
              buffer_entry = buf_entry,
              global_entry = global_entry,
            }
          end
        end
      else
        entries[#entries + 1] = {
          scope = "buffer",
          mode = mode,
          lhs = buf_entry.lhs,
          raw = buf_entry.raw,
          from_repo = true,
          source = buf_entry.source,
          summary = string.format("%s (%s)", buf_entry.desc, buf_entry.source),
        }
      end
    end

    table.sort(entries, function(a, b)
      if #a.raw == #b.raw then
        return a.raw < b.raw
      end
      return #a.raw < #b.raw
    end)

    for i = 1, #entries do
      local short = entries[i]
      if not is_intentional_prefix(mode, short.lhs) then
        for j = i + 1, #entries do
          local long = entries[j]
          if #long.raw > #short.raw and long.raw:sub(1, #short.raw) == short.raw then
            if short.from_repo or long.from_repo then
              prefix_conflicts[#prefix_conflicts + 1] = {
                mode = mode,
                short = short,
                long = long,
              }
            end
          end
        end
      end
    end
  end

  return prefix_conflicts, buffer_shadows
end

local function print_report(
  conflicts,
  metadata_issues,
  prefix_conflicts,
  buffer_shadows,
  mnemonic_warnings,
  registry_index
)
  print(string.format("keymap audit: recorded %d registrations", #state.records))

  if
    #conflicts == 0
    and #metadata_issues == 0
    and #prefix_conflicts == 0
    and #buffer_shadows == 0
    and #mnemonic_warnings == 0
  then
    print "keymap audit: no duplicate repo registrations or keymap metadata issues detected"
    return
  end

  if #conflicts > 0 then
    print(string.format("keymap audit: found %d duplicate lhs registrations", #conflicts))

    for _, conflict in ipairs(conflicts) do
      local winner = conflict.scope == "global" and runtime_winner(conflict.mode, conflict.lhs) or nil
      local header =
        string.format("- [%s] %s %s (%d registrations)", conflict.scope, conflict.mode, conflict.lhs, #conflict.records)
      if winner then
        header = header .. " -> runtime winner: " .. winner
      end
      print(header)
      for _, record in ipairs(conflict.records) do
        print(format_record(record, registry_index))
      end
    end
  end

  if #buffer_shadows > 0 then
    print(string.format("keymap audit: found %d buffer-local vs global shadow(s)", #buffer_shadows))
    for _, shadow in ipairs(buffer_shadows) do
      print(
        string.format(
          "- [%s] %s: buffer %s (%s) shadows global %s",
          shadow.mode,
          shadow.lhs,
          shadow.buffer_entry.desc,
          shadow.buffer_entry.source,
          shadow.global_entry.summary
        )
      )
    end
  end

  if #prefix_conflicts > 0 then
    print(string.format("keymap audit: found %d prefix conflict(s)", #prefix_conflicts))
    for _, conflict in ipairs(prefix_conflicts) do
      print(
        string.format(
          "- [%s] %s (%s) is a prefix of %s (%s)",
          conflict.mode,
          conflict.short.lhs,
          conflict.short.summary,
          conflict.long.lhs,
          conflict.long.summary
        )
      )
    end
  end

  if #metadata_issues > 0 then
    print(string.format("keymap audit: found %d keymap metadata issues", #metadata_issues))
    for _, issue in ipairs(metadata_issues) do
      print("    - " .. issue)
    end
  end

  if #mnemonic_warnings > 0 then
    print(string.format("keymap audit: found %d <leader>/<localleader> mnemonic/group issues", #mnemonic_warnings))
    for _, issue in ipairs(mnemonic_warnings) do
      print("    - " .. issue)
    end
  end
end

local function fail_on_conflict()
  local value = vim.env.KEYMAP_AUDIT_FAIL_ON_CONFLICT
  return value == "1" or value == "true" or value == "yes"
end

function _G.__keymap_audit_finalize()
  load_mapping_plugins()

  local entries = declared_registry_entries()
  local registry_entries = entries
  local registry_index = declared_registry_index(registry_entries)
  local conflicts = group_conflicts(registry_index)
  local metadata_issues = registry_metadata_issues()
  local prefix_conflicts, buffer_shadows = collect_runtime_prefix_and_buffer_conflicts()
  local mnemonic_issues = collect_mnemonic_warnings()
  print_report(conflicts, metadata_issues, prefix_conflicts, buffer_shadows, mnemonic_issues, registry_index)

  if #conflicts > 0 or #metadata_issues > 0 or #prefix_conflicts > 0 or #buffer_shadows > 0 or #mnemonic_issues > 0 then
    if fail_on_conflict() then
      vim.cmd "cquit 1"
      return
    end

    print "keymap audit: issues detected; run `just keymap-audit-check` to fail on them"
  end
end
