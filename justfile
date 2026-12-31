set shell := ["bash", "-uc"]

bootstrap_preinit := "lua dofile(vim.fn.fnamemodify('./scripts/bootstrap_preinit.lua', ':p'))"
bootstrap_helper := "dofile(vim.fn.fnamemodify('./scripts/bootstrap.lua', ':p'))"

default:
	@just --list

install-kitty:
	@bash scripts/install_external_config.sh kitty

install-ghostty:
	@bash scripts/install_external_config.sh ghostty

install-alacritty:
	@bash scripts/install_external_config.sh alacritty

install-wezterm:
	@bash scripts/install_external_config.sh wezterm

install-neovide:
	@bash scripts/install_external_config.sh neovide

stylua:
	@stylua .

stylua-check:
	@stylua --check .

shellcheck:
	@shellcheck scripts/*.sh

lua-check:
	@nvim --headless -u NONE -i NONE -l scripts/lua_check.lua

startuptime:
	@nvim --headless -u NONE -i NONE -l scripts/startuptime.lua

session-check:
	@nvim --headless -u NONE -i NONE -l scripts/session_check.lua

keymap-audit:
	@nvim --headless \
		--cmd "lua dofile(vim.fn.fnamemodify('./scripts/keymap_audit.lua', ':p'))" \
		"+lua _G.__keymap_audit_finalize()" \
		+qa!

keymap-audit-check:
	@KEYMAP_AUDIT_FAIL_ON_CONFLICT=1 nvim --headless \
		--cmd "lua dofile(vim.fn.fnamemodify('./scripts/keymap_audit.lua', ':p'))" \
		"+lua _G.__keymap_audit_finalize()" \
		+qa!

keymap-docs:
	@nvim --headless -u NONE -i NONE \
		--cmd "lua dofile(vim.fn.fnamemodify('./scripts/keymap_docs.lua', ':p'))" \
		+qa!

keymap-docs-check:
	@KEYMAP_DOCS_FAIL_ON_MISSING=1 nvim --headless -u NONE -i NONE \
		--cmd "lua dofile(vim.fn.fnamemodify('./scripts/keymap_docs.lua', ':p'))" \
		+qa!

link-check:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/link_check.lua', ':p')).check()" \
		+qa!

colorscheme-check:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/colorscheme_check.lua', ':p')).check()" \
		+qa!

health-check:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/health_check.lua', ':p')).check()" \
		+qa!

treesitter-audit:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/treesitter_audit.lua', ':p')).check()" \
		+qa!

treesitter-clean:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/treesitter_clean.lua', ':p')).run()" \
		+qa!

update-vscode-unicode-data:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/update_vscode_unicode_data.lua', ':p')).update()" \
		+qa!

_lazy cmd *plugins:
	@if [ -n "{{plugins}}" ]; then \
		nvim --headless \
			--cmd "{{bootstrap_preinit}}" \
			"+Lazy! {{cmd}} {{plugins}}" \
			+qa!; \
	else \
		nvim --headless \
			--cmd "{{bootstrap_preinit}}" \
			"+Lazy! {{cmd}}" \
			+qa!; \
	fi

# Install missing plugins (optional: pass plugin names)
install *plugins:
	@just _lazy install {{plugins}}

# Clean removed or disabled plugins (optional: pass plugin names)
clean *plugins:
	@just _lazy clean {{plugins}}

# Sync plugins: install + clean + update (optional: pass plugin names)
sync *plugins:
	@just _lazy sync {{plugins}}

# Update plugins (optional: pass plugin names)
update *plugins:
	@just _lazy update {{plugins}}

# Restore plugins to versions pinned in lazy-lock.json (optional: pass plugin names)
restore *plugins:
	@just _lazy restore {{plugins}}

# Delete accumulated Neovim state and LSP log files
clean-logs:
	@nvim --headless -u NONE -i NONE \
		"+lua local r = dofile(vim.fn.fnamemodify('./lua/util/logs.lua', ':p')).clean({ delete = true, notify = false }); io.stdout:write(r.message .. '\n')" \
		+qa!

bootstrap-lazy:
	@just sync

bootstrap-treesitter:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua {{bootstrap_helper}}.treesitter_sync()" \
		+qa!

bootstrap-mason:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua {{bootstrap_helper}}.mason_sync()" \
		+qa!

bootstrap-smoke:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua {{bootstrap_helper}}.startup_smoke()" \
		+qa!

profile-smoke-current:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua dofile(vim.fn.fnamemodify('./scripts/profile_smoke.lua', ':p')).check()" \
		+qa!

profile-smoke:
	@set -e; for prof in minimum medium full; do \
		NVIM_TIER=$prof nvim --headless \
			--cmd "{{bootstrap_preinit}}" \
			"+lua dofile(vim.fn.fnamemodify('./scripts/profile_smoke.lua', ':p')).check()" \
			+qa!; \
	done

bootstrap-info:
	@nvim --headless \
		--cmd "{{bootstrap_preinit}}" \
		"+lua {{bootstrap_helper}}.ci_info()" \
		+qa!

bootstrap:
	@just bootstrap-lazy
	@just bootstrap-treesitter
	@just bootstrap-mason
	@just bootstrap-smoke