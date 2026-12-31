# neovim-init.lua

Personal Neovim configuration repository.

This repo started from the broader "Neovim from scratch" style of setup, but it has diverged heavily and should now be treated as a standalone personal config rather than a tutorial or general-purpose starter.

## Overview

The configuration is organized around `lazy.nvim` and split into many small plugin specs under `lua/plugins/`. User-specific bootstrapping and behavior live under `lua/user/`.

Highlights of the current setup:

- `lazy.nvim` auto-bootstrap in [lua/user/lazy.lua](lua/user/lazy.lua)
- LSP, completion, treesitter, testing, task, search, terminal, UI, and language-specific modules
- Default completion engine set in [lua/user/config.lua](lua/user/config.lua) (`blink` by default, optional `nvim-cmp`)
- Mason-based LSP/tool management in [lua/plugins/lsp/mason.lua](lua/plugins/lsp/mason.lua)
- Theme-heavy setup with many colorschemes, a randomizer, and theme-aware custom highlight logic
- Frontend-aware behavior for GUI clients and modern terminals
- Extra non-Neovim tool configs under `external/` and file templates under `templates/`

## Distinctive parts

- Theme-first workflow: [lua/plugins/general/colorscheme-randomizer.lua](lua/plugins/general/colorscheme-randomizer.lua) is wired into a large colorscheme collection, and several custom highlight paths derive their colors from the active scheme instead of pinning a fixed palette.
- Semantic token styling is unusually opinionated: [lua/user/lsp/semantic_tokens.lua](lua/user/lsp/semantic_tokens.lua) generates ccls-style `id0..id19` rainbow semantic token groups from existing theme colors, so semantic highlighting stays aligned with the current colorscheme.
- UI rendering changes based on the current frontend or terminal. [lua/util/client.lua](lua/util/client.lua) detects Neovide, Neovim-Qt, Goneovim, Kitty, WezTerm, Ghostty, Alacritty, and others; [lua/plugins/lsp/symbol-usage.lua](lua/plugins/lsp/symbol-usage.lua) switches between bubble, label, and plain-text renderers accordingly.
- The repo tracks surrounding tooling as part of the setup, not as an afterthought: `external/config/` keeps related GUI and terminal configs, and [templates/esqueleto](templates/esqueleto) stores file templates for C, C++, Python, Rust, Lua, CMake, and Shell.
- Personal workflow keymaps are part of the repo identity, especially quick theme rotation and lightweight selection highlighting under [lua/user/keymap](lua/user/keymap).

## Requirements

Use a recent Neovim version. This config uses modern APIs such as `vim.lsp.config`, `vim.lsp.enable`, `vim.o.winborder`, `vim.lsp.linked_editing_range`, and modern semantic token handling, and it tracks `nvim-treesitter`'s `main` branch, so Neovim `0.12+` / nightly (tested on nightly in CI) is the practical baseline.

Recommended dependencies:

- `git`
- `curl`
- `tar`
- a Nerd Font
- `ripgrep`
- `fd` or another fast file finder
- `tree-sitter-cli` installed via your system package manager, not `npm`. This repo uses `nvim-treesitter`'s `main` branch, and parser install/update expects the CLI to be available.
- native build tools for plugins and parsers:
	- Unix: a C/C++ compiler (`gcc` or `clang`), `make`, and `cmake`
	- Windows: MSVC Build Tools or `clang-cl`, plus `cmake`
- `node` 22+ and `npm` for Mason JS/TS/Markdown packages (such as `ts_ls`, `eslint`, `prettierd`, `markdownlint-cli2`, `js-debug-adapter`), building `local-lua-debugger-vscode` via `lazy.nvim`, and `copilot.lua` (currently disabled by default in [lua/plugins/tool/copilot.lua](lua/plugins/tool/copilot.lua))
- `ruby` if you keep Mason automatic installation enabled, because the default Mason LSP list includes `solargraph`
- language runtimes and external tools you actually use (`python`, `clangd`, `latex`, etc.)

Depending on platform and feature usage, a Rust toolchain (`cargo`/`rustc`) may also be useful for Rust-specific workflows or plugins that need a local Rust build.

Some plugins have extra optional requirements. For example, workspace substitution with `nvim-rip-substitute` benefits from `ripgrep` with `pcre2` support.

## Installation

Clone the repo into Neovim's config directory:

```sh
git clone https://github.com/tan-wei/neovim-init.lua.git ~/.config/nvim
```

Start Neovim:

```sh
nvim
```

Before first launch, make sure the bootstrap dependencies above are installed. This config will bootstrap `lazy.nvim`, build native plugins, update Treesitter parsers, and let Mason install its default toolchain on startup.

After startup, these commands are usually the first things worth checking:

```vim
:checkhealth
:Mason
```

Install optional terminal configurations separately:

```sh
just install-kitty
just install-ghostty
just install-alacritty
just install-wezterm
just install-neovide
```

The installer detects Linux, macOS, and WSL, and overwrites the matching files
under `$XDG_CONFIG_HOME` (or `~/.config`). For Kitty, Ghostty, and Alacritty,
set `DOTFILES_PLATFORM` to `linux`, `macos`, or `wsl` to select a platform
explicitly. WezTerm selects its platform module at runtime. If a tool's config
directory is a symlink directly to its tracked source directory, the installer
replaces that directory symlink with an installed copy.

`just install-neovide` installs `external/config/neovide/config.toml`. Neovide's
config file has no include directive, so the installer concatenates the base
file with the matching platform fragment (`linux.toml`, `macos.toml`, or
`wsl.toml`) into `$XDG_CONFIG_HOME/neovide/config.toml`. The platform fragments
carry the per-OS `[font]` block that mirrors the `guifont` branch in
[lua/user/neovide.lua](lua/user/neovide.lua); the remaining `g:neovide_*` globals
have no config file equivalent and stay there. Note that a Windows-side Neovide
reads `%APPDATA%\neovide\config.toml`, so run the recipe from the environment
that starts Neovide.

The base file also sets `startup-message-capture = false`. Neovide normally
externalizes `ext_messages`/`ext_cmdline` while capturing startup messages, which
makes `noice.nvim` report `You're using a GUI that uses ext_messages`. Disabling
the capture avoids that without CLI flags or environment variables. The trade-off
is that startup errors before the first grid render use Neovim's own `press-enter`
prompt instead of Neovide's overlay.

## Layout

- [init.lua](init.lua): startup entrypoint
- [lua/user](lua/user): user config, options, keymaps, autocommands, LSP setup, semantic token customization
- [lua/plugins](lua/plugins): modular plugin specs grouped by domain
- `lazy-lock.json`: pinned plugin versions (intentionally ignored in git to keep everything latest, :-P)
- `external/`: related tool configs such as kitty, ghostty, alacritty, wezterm, neovide, and goneovim
- `templates/`: file templates
- `spell/`: custom spell additions

## Sessions

Auto-session saves the complete window layout, including nvim-tree windows.
On Neovim 0.13+, nvim-tree rebuilds its own windows when a session is restored,
preserving which tabs had the tree open. Saving a session does not close and
reopen the tree. When no session is restored at startup, the tree opens without
taking focus; a failed restore does not trigger this fallback.

Auto-session's unsupported-window cleanup preserves the `NvimTree` filetype.
Otherwise automatic saves on exit would close the tree before saving and
overwrite a manually saved open-tree layout with a closed-tree layout.

The nvim-tree configuration also adapts the current upstream one-shot
`SessionLoadPost` handler to support repeated session switches, while coalescing
duplicate events. Auto-session loads nvim-tree before restoring any layout.

Sessions previously saved with the close-before-save workaround have no tree
window records. Open the tree where desired and save the session again to record
that layout.

Run `just session-check` for the session regression suite. Each group runs in a
fresh Neovim process with temporary session, config, state, cache and fixture
directories. The checks use installed plugins without touching existing sessions
or project repositories. Failures identify the group and return a nonzero status.

| Group | Coverage |
| --- | --- |
| `layout` | Named sessions, split orientation, files, active editor, cursor, local options, pinned buffers and title |
| `startup` | Automatic cwd restore, no-session fallback, no unrelated last-session restore, saved tree visibility |
| `filters` | Auto-create disabled, existing-session autosave, enable switches, suppressed directories, bypass filetypes and unsupported-window cleanup |
| `directory` | Active-buffer guard, clean directory restore, LSP stop and separator/statusline hooks |
| `git` | Branch-specific session files and restore, named-session autosave; uses a temporary Git repository |
| `scope` | Real Scope tab-local buffer membership save and restore |
| `overseer` | Task serialization, quoting, opt-in at save/restore, disposal, invalid tasks and stale companion-file cleanup |
| `hooks` | Outline close, project-local config sourcing, dropbar preload and CMake/statusline refresh |
| `errors` | Missing/corrupt sessions, error reporting, autosave safety and no startup fallback after failure |
| `commands` | `AutoSession save`, `restore`, `delete` and `toggle` |
| `terminal` | Terminal split preservation and job recreation |
| `tree` | Per-tab visibility, repeated and fresh-process restores, focus preservation and no blank placeholders |
| `tree-cwd` | `cwd_change_handling` across tree-focused, editor-focused, and closed-tree directory switches |
| `glimmer` | Real `tiny-glimmer` + `yanky` paste animations after restoring sessions from dashboard or `nvim-tree` |
| `cross-tier` | Safe restoration of sessions saved in higher tiers (`full`) when reopened in lower tiers (`medium`/`minimum`) |
| `shutdown` | `q`, `qa`, `wq`, tree focus, multiple tabs/splits, exit autosave, and last-buffer deletion through real Snacks bufdelete |

The session engine, nvim-tree, Scope, terminal handling and buffer deletion run
against real installed code. External-effect boundaries (task execution, LSP
clients, trusted project-config loading, Outline, dropbar loading, CMake and UI
refresh) use recording test doubles. These checks verify the configured hooks,
not actual language servers, builds, task processes or picker UI. Git branch
watcher automation is not tested because it is not enabled in this config.

## Jujutsu

Install [Jujutsu (`jj`)](https://docs.jj-vcs.dev/latest/install-and-setup/) on
`PATH`. Existing Git plugins remain available; no repository is automatically
initialized or migrated.

- [NicolasGB/jj.nvim](https://github.com/NicolasGB/jj.nvim) is the main JJ
	interface, loaded by `:J` and its companion commands. Use `:J log`, `:J status`,
	`:J describe`, `:J new`, `:J bookmark create`, `:J split`, or `:J resolve`.
	`:Jdiff` compares the current file with its parent using `codediff.nvim`.
	Destructive-action confirmations remain enabled. JJ shortcuts live under `<leader>G*`
	(and `[G` / `]G` for repeatable JJ hunk jumps); the existing `<leader>j` jump
	namespace is unchanged.
- [MrDwarf7/lazyjui.nvim](https://github.com/MrDwarf7/lazyjui.nvim) opens
	[jjui](https://github.com/idursun/jjui), a lazygit-like terminal interface, with
	`:LazyJui`. It uses a 90% width/height floating window with no transparency.
	Default global keymaps are disabled to preserve the jump namespace. Run it
	from your JJ workspace. Install the separate `jjui` executable on `PATH`, for
	example `brew install jjui`, `paru -S jjui-bin` on Arch, or
	`go install github.com/idursun/jjui/cmd/jjui@latest` (add `$(go env GOPATH)/bin`
	to `PATH`). Use `:checkhealth lazyjui` to check dependencies.
- [julienvincent/hunk.nvim](https://github.com/julienvincent/hunk.nvim) adds
	file/hunk/line selection for interactive splitting and squashing. It loads on
	`:HunkDiffEditor` / `:HunkDiffView` and uses a compact file tree with quit
	confirmation. To let JJ launch it, merge this into your JJ user config
	(`jj config edit --user`):

	```toml
	[ui]
	diff-editor = [
		"nvim", "-c",
		'lua vim.api.nvim_cmd({cmd="HunkDiffEditor", args=vim.fn.argv()}, {})',
		"--", "$left", "$right", "$output",
	]
	```

	This uses Neovim's argument list for paths, including paths containing spaces.
	JJ launches a separate Neovim instance, including when invoked from `:J split`.
	In hunk, `a` selects a line, `A` selects a hunk, `<leader><CR>` accepts, and `q`
	aborts. The JJ user config is not changed automatically.

- [rafikdraoui/jj-diffconflicts](https://github.com/rafikdraoui/jj-diffconflicts)
	provides `:JJDiffConflicts` for resolving Jujutsu conflict markers inside a
	Neovim diff view. To use it with `jj resolve --tool diffconflicts`, add to
	`~/.config/jj/config.toml`:

	```toml
	[merge-tools.diffconflicts]
	program = "nvim"
	merge-args = [
		"-c", "let g:jj_diffconflicts_marker_length=$marker_length",
		"-c", "JJDiffConflicts!", "$output", "$base", "$left", "$right",
	]
	merge-tool-edits-conflict-markers = true
	```

Lualine keeps the existing Git branch/status components in Git-only repositories.
Inside a JJ workspace (including colocated Git/JJ repositories), they are replaced
by a theme-aware JJ badge: change ID, `*` for a nonempty change or `∅` for an empty
one, and prominent conflict/divergence warnings. Bookmarks appear above 100 columns
(falling back to `← <bookmark>` for the closest ancestor bookmark when `@` has no
direct bookmark); the first description line appears above 150 columns. Long text is truncated
without breaking UTF-8. `JJ ...` means loading and `JJ ?` means the query failed.
Click the badge to open status for that workspace, even when the editor's current
directory points elsewhere.
Git blame is hidden there because Git HEAD is not JJ's working-copy change.

JJ status queries are asynchronous, cached per workspace, and throttled to at most
once per second on buffer entry (`BufEnter`), save (`BufWritePost`), focus return
(`FocusGained`), terminal leave (`TermLeave`), or directory change (`DirChanged`).
Like `jj status`, the query snapshots saved working-copy changes; unsaved buffer
edits are not included. Redrawing Lualine never runs JJ.

Other community options include
[jiejie.nvim](https://github.com/jceb/jiejie.nvim) (Fugitive-style) and
[neojj](https://github.com/NicholasZolton/neojj) (Magit-style). These are not installed alongside the primary interface to avoid overlapping
workflows. [vcsigns.nvim](https://github.com/algmyr/vcsigns.nvim) is worth considering
for native JJ gutter signs, especially in non-colocated repositories; the existing
Gitsigns setup is retained, so its Git-based signs/actions are not JJ-aware.

## Customization

The lowest-friction entry points are:

- [lua/user/config.lua](lua/user/config.lua): top-level user switches such as completion engine, indent scope mode, and `icon_provider` (`"real-icons"` for Kitty-graphics PNG/SVG icons via `real-icons.nvim` when supported, or `"devicons"`)
- [lua/user/profile.lua](lua/user/profile.lua): centralized `minimum` / `medium` / `full` performance profile manifest
- [lua/user/local.lua.example](lua/user/local.lua.example): template for gitignored machine-local overrides (`cp lua/user/local.lua.example lua/user/local.lua`)
- [lua/user/keymap](lua/user/keymap): centralized personal mappings (`plain.lua`, `lazy.lua`, `buffer.lua`, `which_key.lua`, `registry.lua`)
- [lua/user/options.lua](lua/user/options.lua): editor defaults
- [lua/user/lsp](lua/user/lsp): LSP handlers, per-server settings, semantic token styling

If you want to remove or swap functionality, the corresponding plugin specs are usually under a matching folder in `lua/plugins/`.

### Performance profiles (`minimum` / `medium` / `full`)

For running this repo smoothly across machines of different performance tiers, copy [lua/user/local.lua.example](lua/user/local.lua.example) to `lua/user/local.lua` (`cp lua/user/local.lua.example lua/user/local.lua`, gitignored, never committed), or run `:ProfileSet <minimum|medium|full>` inside Neovim. Precedence is `NVIM_TIER` env var > `lua/user/local.lua` > default `full` (`NVIM_PROFILE` remains reserved for `profile.nvim`).

- **`minimum`**: ultra-lightweight for weak machines/servers — disables LSP, Mason, Treesitter plugins, heavy pollers, and all animations; keeps minimal `blink.cmp` (`buffer` + `path`), core editing, `fzf-lua`, `oil`/`nvim-tree`, `gitsigns`, `toggleterm`, lean `lualine`, and 6 classic colorschemes.
- **`medium`**: full coding workflow for mid/low-spec dev machines — keeps LSP, `blink.cmp`, core Treesitter, `conform`/`nvim-lint`, Git/JJ, DAP, Neotest, Overseer, and ToggleTerm, while disabling animations/redraw plugins, heavy background pollers (`ecolog2`, `symbol-usage`, `git-blame`, `copilot`), media plugins, and trimming colorschemes to 15 classics.
- **`full`** *(default)*: all plugins, visual effects, and all registered colorschemes.

Use `:ProfileInfo` to inspect the active tier and plugin counts, and `just profile-smoke` to smoke-test all three profiles.

## Keymap inventory

This section is the repo-level source of truth for repo-owned keymaps.

Maintenance contract:

1. Any change that adds, removes, or repurposes a keymap in [lua/user/keymap/plain.lua](lua/user/keymap/plain.lua), [lua/user/keymap/lazy.lua](lua/user/keymap/lazy.lua), [lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua), [lua/user/keymap/which_key.lua](lua/user/keymap/which_key.lua), [lua/user/autocommands.lua](lua/user/autocommands.lua), or plugin specs with `M.keys` must update this section in the same change.
2. If a key replaces a core Neovim mapping, keep the `Overrides builtin` and `Replaced meaning` columns in sync. For builtin-like normal-mode slots (`g*`, `z*`, `<C-w>*`, single-key, `Ctrl-letter`), add `conflict.builtin` or at least `conflict.note` in the registry entry so the audit knows the slot was reviewed.
3. Centralized `[` / `]` entries must declare whether they are bracket `motion` or bracket `action` via `symbol = { ... }`. Bracket motions are expected to be previous/next pairs and repeat through demicolon; bracket actions must opt out with `symbol.repeatable = false`.
4. Centralized `>` / `<` / `=` entries are treated as operator-style actions, not navigation prefixes. They must declare `symbol = { family = "operator", role = "action", repeatable = false, ... }`.
5. `(` / `)` / `{` / `}` stay reserved for native motions rather than repo-defined prefix families.
6. Buffer-local mappings should be documented with their scope, not only by key.

Scope notes:

- This inventory focuses on repo-owned mappings and repo-generated prefixes.
- It does not fully expand upstream default plugin mappings inherited from plugins, such as `nvim-tree`'s `default_on_attach()` defaults.
- `mapleader` is `\` (global) and `maplocalleader` is `<Space>` (buffer/filetype-local), configured in [lua/user/config.lua](lua/user/config.lua).
- Plugin-local bracket families that are still generated outside the centralized registry, such as toggle.nvim's `[o` / `]o`, are documented here but are not yet covered by the symbol-family audit.

### Symbol families

- `[` / `]` are the repo's navigation family. Use them for previous/next style motions like `[b` / `]b`; centralized motion entries should be repeatable with demicolon.
- `[` / `]` may still host actions when Neovim or a plugin already uses that syntax, such as Yanky's `[p` / `]p`, but those entries should explicitly opt out of repeatability.
- `>` / `<` / `=` are operator-style action families. Keep them for transforms such as Yanky's shifted or filtered puts, not for next/previous navigation.
- `(` / `)` / `{` / `}` are kept for native motions rather than repo-owned prefix namespaces.

### Ctrl / Alt / Function / Special keys

| Mode | Key | Current meaning | Overrides builtin | Replaced meaning / notes |
| --- | --- | --- | --- | --- |
| `n` | `<C-Up>`, `<C-Down>`, `<C-Left>`, `<C-Right>` | Resize splits | No | Repo-owned resize shortcuts |
| `n` | `<C-h>`, `<C-j>`, `<C-l>` | Treewalker structural navigation (left / down / right) | Yes | Replaces core `<C-h>` / `<C-j>` / `<C-l>` with syntax-aware movement |
| `n` | `<C-k>` | Treewalker structural navigation (up) | No | Reviewed normal-mode Ctrl-letter slot |
| `n` | `<C-\>` | Toggle floating terminal | No | Lazy trigger in [lua/user/keymap/lazy.lua](lua/user/keymap/lazy.lua) for toggleterm; leaves `<C-\>` prefix free in insert/terminal modes |
| `i`, `t` | `<C-\><C-\>` | Toggle floating terminal | No | Double-tap in insert/terminal modes so built-in `<C-\><C-n>` stays intact |
| `t` | `<Esc>`, `jk`, `<C-h>`, `<C-j>`, `<C-k>`, `<C-l>` | Exit terminal mode / move between windows | Yes | Buffer-local in toggleterm buffers ([lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua)) |
| `n` | `<C-q>` | Switch nvim-recorder macro slot | Yes | Managed by [lua/plugins/register/nvim-recorder.lua](lua/plugins/register/nvim-recorder.lua); mirrored as `<leader>qs` |
| `n` | `<C-w>z`, `<C-w>_`, `<C-w>\|`, `<C-w>=` | windows.nvim maximize / equalize helpers | Yes | Replaces core window commands with plugin implementations |
| `n`, `v` | `<C-a>`, `<C-x>` | dial.nvim increment / decrement | Yes | Replaces core numeric increment / decrement with dial logic |
| `n` | `<C-n>`, `<C-p>` | Yank history next / previous | Yes | Replaces normal-mode slots with Yanky ring navigation |
| `i`, `s` | `<C-n>`, `<C-p>` | LuaSnip next / previous choice | Yes | Replaces insert/select completion-style navigation |
| `i` | `<C-g>s`, `<C-g>S` | nvim-surround insert pair / insert pair on new lines | No | Repo-owned explicit `<Plug>` mappings for nvim-surround |
| `n` | `<M-1>`, `<M-2>`, `<M-3>`, `<M-4>`, `<M-5>`, `<M-6>`, `<M-7>`, `<M-8>`, `<M-9>` | Go to BufferLine ordinal slot 1–9 | No | Repo-owned `bufferline.nvim` direct jumps |
| `n`, `v`, `x` | `<M-j>`, `<M-k>` | Move line / block up or down | No | Repo-owned move.nvim mappings |
| `n`, `v` | `<M-h>`, `<M-l>` | Move character / block left or right | No | Repo-owned move.nvim mappings |
| `n` | `<M-H>`, `<M-L>` | Move word left / right | No | Repo-owned move.nvim mappings (moved out of `<leader>w`) |
| `n`, `o`, `x` | `<M-w>`, `<M-e>`, `<M-b>` | Spider subword motions | No | Repo-owned alternative word motions |
| `n`, `x` | `<M-q>` | Toggle multicursor | No | Repo-owned multicursor entrypoint |
| `i` | `<M-e>` | nvim-autopairs fast-wrap | No | Repo-owned insert helper |
| `n`, `x` | `<Up>`, `<Down>` | Add cursor above / below | Yes | Replaces plain cursor movement with multicursor actions |
| `n` | `<C-LeftMouse>`, `<C-LeftDrag>`, `<C-LeftRelease>` | Multicursor mouse interactions | Yes | Replaces core mouse selection behavior |
| `n` | `<S-h>`, `<S-l>` | Previous / next visible buffer | Yes | Cycles in bufferline visual order (`BufferLineCyclePrev` / `BufferLineCycleNext`, with `:bprevious` / `:bnext` fallback); replaces `H` / `L` screen-line motions |
| `n` | `<F1>` | Toggle profiling | No | Repo-owned profile.nvim helper |
| `n` | `<F2>` | Live rename | No | Repo-owned rename helper |
| `v` | `<F3>`, `<F4>` | Add / remove highlight | No | Repo-owned highlighting helpers |
| `n` | `<F5>` | `OverseerRun` | No | Repo-owned task runner shortcut |
| `n` | `<F6>` | DAP continue | No | Repo-owned debug helper |
| `n` | `<F7>` | `OverseerShell` | No | Repo-owned one-off shell task shortcut |
| `n` | `<F8>` | Randomize colorscheme | No | Repo-owned theme rotation shortcut |
| `n` | `<S-F8>`, `<F20>` | Pick registered colorscheme | No | Both `<S-F8>` and `<F20>` bound for terminal keycode compatibility |
| `n` | `<F9>`, `<F10>`, `<F11>` | DAP breakpoint / step over / step into | No | Repo-owned debug helpers |
| `n`, `t` | `<M-n>`, `<M-p>`, `<M-s>`, `<M-r>` | Cycle next/previous terminal, select terminal by tag, rename tag | No | Buffer-local in toggleterm buffers ([lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua)) |
| `n`, `i`, `t` | `<F12>` | Toggle / restore active toggleterm | No | Shares view memory with `<C-\>` and `<leader>T*` |
| `n`, `i`, `t` | `<S-F12>`, `<F24>` | New tagged toggleterm (prompts for optional tag) | No | Both `<S-F12>` and `<F24>` bound for terminal keycode compatibility |
| `n` | `<F17>`, `<F23>` | DAP terminate / step out | No | Repo-owned debug helpers |

### `g*` keys

| Mode | Key | Current meaning | Overrides builtin | Replaced meaning / notes |
| --- | --- | --- | --- | --- |
| `n` | `gD` | LSP declaration | Yes | Replaces core declaration jump with LSP declaration |
| `n` | `gd` | LSP definition | Yes | Replaces core local-definition jump with LSP definition |
| `n` | `gI` | LSP implementation | Yes | Replaces core `gI` (insert text in column 1) |
| `n` | `gr` | LSP references | Yes | Replaces core `gr` (virtual replace with char) and deletes Neovim `gr*` defaults |
| `n` | `gl` | Diagnostic float | No | Repo-owned diagnostics slot |
| `n`, `x` | `ga` | EasyAlign | Yes | Replaces core character info display |
| `n`, `x` | `gx` | `Browse` open under cursor | Yes | Replaces builtin open-under-cursor behavior with gx.nvim's `:Browse` |
| `n`, `v` | `g<C-a>`, `g<C-x>` | dial.nvim gnormal / gvisual increment / decrement | Yes | Replaces core `g<C-a>` / `g<C-x>` numeric operations |
| `n`, `x` | `gCr` | coerce motion / visual transform entrypoint | No | Repo-owned transform slot |
| `n`, `x` | `gc` | Comment.nvim toggle linewise comment | Yes | Replaces Neovim builtin `gc` commenting operator (`mappings = false` in `Comment.lua`) |
| `n` | `gcc` | Comment.nvim toggle current line comment | Yes | Replaces Neovim builtin `gcc` line commenting |
| `n`, `x` | `gb` | Comment.nvim toggle blockwise comment | No | Explicit `<Plug>` mapping in `plain.lua` |
| `n` | `gbc`, `gco`, `gcO`, `gcA` | Comment.nvim toggle block / insert comment below, above, EOL | No | Explicit mappings in `plain.lua` |
| `n`, `x` | `gS` | mini.splitjoin toggle split/join | No | Explicit mappings in `plain.lua` (split or join function arguments, arrays, dicts) |
| `n`, `x` | `g=` | mini.operators evaluate text | No | Explicit mappings in `plain.lua` (Lua expression evaluation; `g==` for line) |
| `n` | `g==`, `gmm`, `gss` | mini.operators linewise evaluate / multiply / sort | No | Explicit line-operator mappings in `plain.lua` |
| `n`, `x` | `gm` | mini.operators multiply (duplicate) text | Yes (`n`) | Replaces builtin `gm` (middle of screen line); explicit mappings in `plain.lua` |
| `n`, `x` | `gs` | mini.operators sort text | Yes (`n`) | Replaces builtin `gs` (sleep); explicit mappings in `plain.lua` |

### `z*` and fold-related keys

| Mode | Key | Current meaning | Overrides builtin | Replaced meaning / notes |
| --- | --- | --- | --- | --- |
| `n` | `zR`, `zM`, `zr`, `zm` | ufo fold open / close helpers | Yes | Replaces core fold controls with ufo implementations |
| `n` | `zC` | fold-cycle `close_all()` | Yes | Replaces core recursive fold close |
| `n` | `K` | Peek folded lines, else hover | Yes | Replaces core `keywordprg` / help behavior |
| `n` | `<Tab>`, `<S-Tab>` | fold-cycle open / close | Yes for `<Tab>` | `<Tab>` replaces jump-list forward (`<C-i>` equivalent); `<S-Tab>` is a repo-owned slot |

### `[` / `]` / operator families

| Mode | Key | Current meaning | Overrides builtin | Replaced meaning / notes |
| --- | --- | --- | --- | --- |
| `n` | `[b`, `]b` | Previous / next buffer | No | Bracket motion family; repeatable with demicolon |
| `n`, `x` | `[e`, `]e` | Previous / next delimiter | No | sort.nvim bracket motion family; repeatable with demicolon |
| `n` | `[S`, `]S` | Previous / next scrollview mark | No | Bracket motion family; repeatable with demicolon |
| `n` | `[g`, `]g` | Previous / next git hunk | No | Bracket motion family; repeatable with demicolon |
| `n` | `[G`, `]G` | Previous / next JJ hunk | No | Bracket motion family; diffs buffer against `@-` (with merge fallback), repeatable with demicolon |
| `n` | `[q`, `]q` | Previous / next quickfix item | Yes | Replaces builtin `:cprevious` / `:cnext` with demicolon-repeatable wrapper |
| `n` | `[l`, `]l` | Previous / next location-list item | Yes | Replaces builtin `:lprevious` / `:lnext` with demicolon-repeatable wrapper |
| `n` | `[x`, `]x` | Previous / next merge conflict | No | diffs.nvim buffer-local maps in conflicted files |
| `n` | `[r`, `]r` | Previous / next reference | No | Refjump motion family; repeatable with demicolon |
| `n` | `[p`, `]p`, `[P`, `]P` | Yanky indent-aware put | Yes | Bracket action family; intentionally non-repeatable |
| `n` | `>p`, `<p`, `>P`, `<P`, `=p`, `=P` | Yanky shift / filter put helpers | Yes | Operator-style action family; intentionally non-repeatable |
| `n`, `x` | `[m`, `]m`, `[M`, `]M` | Multicursor match add / skip | No | Repo-owned multicursor navigation |
| `n` | `[t`, `]t`, `[T`, `]T` | Previous / next test, previous / next failed test | No | Repo-owned neotest motions; custom demicolon repeat wrapper |
| `n`, `x`, `o` | `[F`, `]F`, `[f`, `]f`, `[C`, `]C`, `[O`, `]O`, `[K`, `]K`, `[,`, `],`, `[Z`, `]Z` | Previous / next function start/end, class start, loop start, conditional, parameter, treesitter fold | No | `nvim-treesitter-textobjects` (`main` branch); repeatable with demicolon |
| `n` | `[o{option}`, `]o{option}` | toggle.nvim previous / next option state | No | Plugin-generated toggle prefix family |

### Bare keys and text-object families

| Mode | Key | Current meaning | Overrides builtin | Replaced meaning / notes |
| --- | --- | --- | --- | --- |
| `n`, `x` | `y` | Yanky yank | Yes | Replaces core yank with yank-ring aware yank |
| `n` | `p`, `P`, `gp` | Yanky put family | Yes | Replaces core put family with yank-ring aware put |
| `n` | `gzd`, `gzt`, `gzi`, `gzr` | goto-preview definition / type / implementation / references | No | Requires LSP support for the requested method |
| `n` | `gzP` | Close goto-preview windows | No | Closes all goto-preview windows, not only the current one |
| `n` | `n`, `N` | hlslens-enhanced next / previous match | Yes | Replaces builtin `n` / `N` with hlslens overlay |
| `n` | `*`, `#` | hlslens-enhanced next / previous word match | Yes | Replaces builtin `*` / `#` with hlslens overlay |
| `n` | `g*`, `g#` | hlslens-enhanced next / previous partial-word match | Yes | Replaces builtin `g*` / `g#` with hlslens overlay |
| `n`, `x`, `o` | `f`, `F`, `t`, `T` | Flash character motions | Yes | Replaces builtin character motions; repeats through demicolon |
| `n` | `cr` | coerce current word | No | Repo-owned transform entrypoint |
| `n` | `m` | marks.nvim set mark | Yes | Replaces builtin `m` mark command (`default_mappings = false` in `marks.lua`) |
| `n` | `m,`, `m;`, `m]`, `m[`, `m:`, `m}`, `m{`, `dm`, `dm-`, `dm=`, `dm<Space>`, `m0`, `m1`, `m2`, `m3`, `m4`, `m5`, `m6`, `m7`, `m8`, `m9`, `dm0`, `dm1`, `dm2`, `dm3`, `dm4`, `dm5`, `dm6`, `dm7`, `dm8`, `dm9` | marks.nvim mark & bookmark navigation / deletion | No | Explicit mappings in `plain.lua` |
| `n` | `ys`, `yss`, `yS`, `ySS`, `ds`, `cs`, `cS` | nvim-surround add / delete / change surrounding pair | No | Explicit `<Plug>` mappings (`nvim_surround_no_mappings = true`); visual `gS` left free for `mini.splitjoin` |
| `x` | `S` | nvim-surround add pair around visual selection | Yes | Replaces builtin visual `S` (substitute lines) |
| `n` | `co`, `ct`, `cb`, `c0` | Resolve conflict with ours / theirs / both / neither | No | diffs.nvim buffer-local maps in conflicted files |
| `i` | `jk`, `kj` | Exit insert mode | No | Repo-owned insert escape shortcuts |
| `v` | `<`, `>` | Reindent and keep selection | Yes | Extends core indent behavior to preserve selection |
| `v` | `p` | Black-hole delete then paste | Yes | Avoids clobbering unnamed register |
| `x` | `J`, `K` | Move selected block down / up | Yes | Replaces core visual/block behavior |
| `n` | `-` | Open Oil float | Yes | Replaces core first-nonblank line motion |
| `n` | `q`, `Q`, `cq`, `yq`, `dq`, `##` | nvim-recorder record / play / edit / yank / delete macros / add breakpoint | Mixed | Managed by [lua/plugins/register/nvim-recorder.lua](lua/plugins/register/nvim-recorder.lua); mirrored under `<leader>q*` |
| `n` | `q` in `qf`, `help`, `man`, `lspinfo` buffers | Close auxiliary window | Yes | Buffer-local override of macro recording key |
| `n` | `yo{option}`, `[o{option}`, `]o{option}`, `yos` | toggle.nvim toggle / off / on option & status dashboard | No | Built-ins: `b` (bg), `cl` (conceal), `d`/`D` (diff), `l` (list), `n` (number), `r` (relnumber), `w` (wrap), `-` (cursorline); custom: `a` (autosave), `f`/`F` (buffer/global autoformat), `g` (git blame), `h` (inlay hints), `H` (hardtime), `i` (indent-blankline), `m` (render-markdown), `p` (pin buffer), `S` (spell), `t` (twilight), `T` (table mode), `v` (tunnel vision), `x` (diagnostics) |
| `o`, `x` | `ii`, `ai`, `aI`, `iI`, `R`, `ag`, `ig`, `iS`, `aS`, `C`, `io`, `ao`, `iq`, `aq`, `Q`, `r`, `gG`, `i_`, `a_`, `\|`, `a\|`, `iv`, `av`, `ik`, `ak`, `L`, `in`, `an`, `!`, `iz`, `az`, `im`, `am`, `gw`, `gW`, `g;`, `iN`, `aN`, `.`, `i,`, `a,`, `iF`, `aF`, `i#`, `a#`, `iD`, `aD` | Extra text objects (indentation, subword, brackets, quotes, values, keys, numbers, diagnostics, folds, chain members, notebook cells, filepaths, colors, etc.) | Mixed | Managed via [lua/user/keymap/lazy.lua](lua/user/keymap/lazy.lua) for `nvim-various-textobjs` |
| `x`, `o` | `af`, `if`, `ac`, `ic`, `aa`, `ia`, `al`, `il`, `aC`, `iC`, `a/`, `i/`, `a=`, `i=` | Tree-sitter text objects (function, class, parameter, loop, conditional, comment, assignment) | No | Managed via [lua/user/keymap/plain.lua](lua/user/keymap/plain.lua) for `nvim-treesitter-textobjects` (`main` branch) |

### `<leader>` families

`<leader>` is `\\`. The table below lists repo-owned namespaces and leaf keys.

| Prefix | Leaf keys | Current meaning | Overrides builtin | Notes |
| --- | --- | --- | --- | --- |
| `<leader><leader>` | `a`, `b`, `g`, `o`, `r`, `s`, `S`, `t` | Quick L2 shortcuts: code actions, buffer menu, grug-far, outline, rename, Flash, Trouble diagnostics | No | High-frequency quick namespace; existing `<leader>` equivalents kept during transition |
| `<leader>[`, `<leader>]` | `[`, `]` | Swap syntax sibling left / right | No | sibling-swap.nvim; repeatable with `.` |
| `<leader>A` | `A` | Dashboard (Snacks / Alpha) | No | Standalone action |
| `<leader>a` | `an`, `ap`, `af`, `aF` | Swap next/previous parameter or function (`nvim-treesitter-textobjects`) | No | AST swap namespace (`medium`+) |
| `<leader>n` | `na` | `NodeAction` | No | Tree-sitter node actions |
| `<leader>b` | `ba`, `bb`, `bn`, `bi`, `bI`, `bc`, `bC`, `bo`, `bO`, `bu`, `bxx`, `bxo`, `bxs`, `bxh`, `bxe`, `bxd`, `bxf`, `be`, `br`, `by`, `bY`, `b<Tab>`, `bp`, `bP`, `bf`, `bh`, `bl`, `bH`, `bL`, `bm`, `bM`, `bsd`, `bsl`, `bst`, `bsr` | Buffer navigation, alternate, close (current/force/others/unpinned/all/left/right, batch close menu/outside-cwd/saved/hidden/empty/directory/filetype), move left/right, new/reload/yank path, pick, menu, sort, indent-blankline toggle, and other-file submenu (`bO`) | No | Buffer namespace |
| `<leader>bO` | `bOo`, `bOt`, `bOv`, `bOs`, `bOc` | Open alternate file, test file, vsplit, split, or clear remembered target (`other.nvim`) | No | Alternate-file submenu for C/C++, Rust, Python, Go, and Lua |
| `<leader>C` | `Cs`, `Ci`, `CI`, `Ca`, `CS`, `Ct`, `Cm`, `CD`, `Ch`, `Cf`, `Cc`, `C3`, `C5` | clangd / C++ helper actions (`Ch` opens `ccls.nvim` hierarchy submenu) | No | C++ namespace |
| `<leader>Ch` | `Chi`, `Cho`, `Chb`, `Chd`, `Chm`, `Chf`, `Cht`, `Chv` | `ccls.nvim` incoming/outgoing call hierarchy, base/derived classes, member vars/functions/types, and variable refs | No | C++ ccls hierarchy submenu (`full` tier) |
| `<leader>c` | `c` | Close current buffer | No | Standalone action |
| `<leader>D` | `Da`, `Dc`, `De`, `DE`, `Dj`, `Dk`, `Dl`, `Dn`, `DN`, `Dp`, `DP`, `Dr`, `DR`, `Du`, `Dx` | DAP persisted/advanced/condition/log breakpoints, virtual-text reveal, next/prev breakpoint (`;` / `,` repeatable), clear breakpoints, exception filters, REPL, run last, run to cursor, UI toggle, eval (`n`/`x`), stack down/up | No | Debug namespace (`nvim-dap` + `dap-breakpoints.nvim`) |
| `<leader>d` | `d` | Dropbar pick | No | Standalone action |
| `<leader>E` | `En`, `EN`, `Er`, `Em`, `EM`, `Ed`, `ED`, `Ex`, `Eo`, `Ej`, `Ek`, `Ey` | Genghis current-file ops: new (same dir / in folder), rename / move (LSP), move selection to new file (`x`), duplicate, trash, `chmod +x`, reveal in explorer, sibling file nav, yank paths | No | File operations namespace (`nvim-genghis`); `Ey` opens the copy submenu |
| `<leader>Ey` | `Eyr`, `Eyp`, `Ey~`, `Eyn`, `Eyd`, `EyD`, `Eyf` | Copy relative/absolute/tilde filepath, filename, relative/absolute directory, or file itself (macOS) | No | Genghis copy submenu |
| `<leader>e` | `e` | Toggle NvimTree | No | Standalone action |
| `<leader>F` | `F` | Live grep with args | No | Standalone action |
| `<leader>f` | `f` | Find files | No | Standalone action |
| `<leader>G` | `Gb`, `Gc`, `Gd`, `GD`, `GP`, `Gj`, `Gl`, `Gm`, `Gn`, `Gq`, `Gr`, `Gs`, `Gu` | JJ bookmarks, `JJDiffConflicts`, `Jdiff`, `Difft`, `DifftPick`, `LazyJui`, log, describe, new, squash, resolve, status, undo | No | Jujutsu (JJ) namespace |
| `<leader>g` | `gB`, `gb`, `gc`, `gC`, `gd`, `gD`, `gh`, `gH`, `gl`, `gm`, `gn`, `gj`, `gk`, `gp`, `gr`, `gR`, `gs`, `gu`, `go`, `gv` | Git blame, branches, commits, CodeDiff, diff, Diffview open/history, LazyGit, GitMessenger, Neogit, hunk operations, status, VGit previews | No | Git namespace; `gv` opens the VGit group |
| `<leader>gv` | `gvd`, `gvf`, `gvb`, `gvh`, `gvl`, `gvc`, `gvs` | VGit project/file diff, blame, file history, commit log/overview, stashes | No | Read-only view entry points; staging/resetting stays with Gitsigns |
| `<leader>h` | `h` | Clear search highlight | No | Standalone action |
| `<leader>H` | `Hs`, `He`, `Hc`, `Hl`, `Hf`, `Hn`, `Hp`, `H]`, `H[`, `H}`, `H{`, `Hq`, `Ht` | vim-highlighter word/selection/position highlights, pattern/color/nearest jumps, search-to-quickfix export (`Hq`), and TunnelVision symbol focus (`Ht`) | No | Highlight namespace; prefix `Hs` with a count to pick a specific color slot |
| `<leader>Ht` | `Htt`, `Hta`, `Htf`, `Htd`, `Htc`, `Htj`, `Htk` | TunnelVision symbol focus: toggle, add track, flow mode, dynamic mode, clear, next/prev occurrence (`;` / `,` repeatable) | No | TunnelVision submenu (`tunnelvision.nvim`); also toggled via `yov` |
| `<leader>j` | `jj`, `jk`, `jcj`, `jck`, `jgj`, `jgk`, `jhj`, `jhk`, `jqj`, `jqk`, `jv`, `jl` | Portal jumplist / changelist / grapple / harpoon / quickfix jumps, mini.jump2d visible word / line | No | Jump namespace; `jv` / `jl` from mini.jump2d |
| `<leader>L` | `Ld`, `Lr` | Linediff and reset | No | Line-diff namespace |
| `<leader>l` | `la`, `ld`, `lD`, `lf`, `lF`, `lh`, `li`, `lI`, `lj`, `lk`, `ll`, `lo`, `lq`, `lr`, `ls`, `lS`, `lv`, `lR` | LSP code actions, diagnostics, symbols, format, hover, rename, signature, outline, Python venv, refactor | No | LSP namespace; `lR` opens the refactoring.nvim group |
| `<leader>lR` | `lRs`, `lRe`, `lRE`, `lRv`, `lRi`, `lRI` | Refactor select, extract function / to file, extract variable, inline variable / function | No | refactoring.nvim (`n` / `x` operators) |
| `<leader>M` | `Mg`, `Mj`, `Ms`, `Mt` | Grapple mark / select / scopes / tags | No | Marks namespace |
| `<leader>m` | `ma`, `mm`, `mn`, `mp`, `m1`, `m2`, `m3`, `m4` | Harpoon toggle, menu, prev/next, select slot | No | Harpoon namespace |
| `<leader>o` | `o` | Smart open (frecency) | No | Standalone action |
| `<leader>P` | `Pv`, `PV`, `Pe`, `PE`, `Pi`, `PI`, `Pp`, `PP`, `Pc`, `Pd`, `Ps`, `Pq`, `Pr`, `Pl` | Debug print var / motion / prompt / plain (below/above), comment toggle, delete, search, quickfix, reset counter, select logger | No | debugprint.nvim namespace (`n` / `x`); per-project logger presets via `.nvim/nvim.lua` |
| `<leader>p` | `pd`, `pc`, `pu`, `pU`, `pf`, `ps`, `pv`, `pt`, `po` | Overlook peek / close / restore / focus / split / vsplit / tab / current window | No | Popup namespace |
| `<leader>Q` | `Qq`, `Ql` | Toggle quickfix / location list (`quicker.nvim`) | No | Quickfix / Loclist namespace |
| `<leader>q` | `qq`, `qp`, `qs`, `qe`, `qy`, `qd`, `qb` | Macro start/stop, play, switch slot, edit, yank, delete, add breakpoint | No | Macro namespace |
| `<leader>R` | `Rr`, `Rs`, `RS`, `Rf`, `Rh`, `Rc`, `Rl`, `RL`, `Rv`, `Rm` | REPL run / restart / sniprun / focus / hide / send file / send until cursor / send line / visual selection (`x`) / motion | No | REPL namespace |
| `<leader>r` | `rc`, `rf`, `rs` | RunCode / RunFile / stop runner | No | Run namespace |
| `<leader>S` | `S` | Fast local regex substitute in current buffer (`nvim-rip-substitute`, `n` / `x`) | No | Standalone action (`medium`+) |
| `<leader>s` | `ss`, `sS`, `sy`, `sg`, `sf`, `si`, `s.`, `s:`, `s/`, `sa`, `sb`, `sc`, `sC`, `sd`, `sh`, `sk`, `sm`, `sM`, `so`, `sp`, `sr`, `sR`, `st`, `sw` | Flash, grug-far, yank history, resume last search, command/search history, AST grep, buffer search, colorschemes, commands, workspace diagnostics, help, keymaps, marks, man, frecent files, pickers, recent files, registers, todos, word/selection grep | No | Search namespace |
| `<leader>T` | `Ta`, `Tf`, `Th`, `Tn`, `Tr`, `Ts`, `Tv` | Toggle all, float/horizontal/vertical terminal, new tagged terminal (`Tn`), rename tag (`Tr`), select/summon terminal (`Ts`) | No | Terminal namespace (`toggleterm.nvim`) |
| `<leader>t` | `tm`, `tg`, `tr`, `tu`, `tn`, `td`, `tl`, `tc`, `ts`, `to`, `tp`, `tw`, `tj`, `tk` | Table mode, TOC, neotest run / debug / output / panel / watch / failed-test jumps | No | Table / TOC / test namespace |
| `<leader>u` | `ut`, `uu`, `uU`, `uc` | Undo tree (`Atone`, `n`), selective line undo / sweep / char undo (`select-undo.nvim`, `x`) | No | Undo namespace (preserves built-in Visual `gu` / `gU` case operators) |
| `<leader>W` | `Wp`, `Ws`, `Wx` | Pick window (`WindowPick`), enter `WinShift` move mode, or swap windows (`WinShift swap`) | No | Window namespace (`full` tier) |
| `<leader>w` | `wl`, `ws`, `wd`, `wt` | Session management (load / save / delete / toggle) | No | Workspace namespace |
| `<leader>x` | `xg`, `xr` | CellularAutomaton effects | No | Repo-owned extras/effects namespace |
| `<leader>V` | `V` | Toggle Venn ASCII/Unicode diagram drawing mode (`H/J/K/L` lines, Visual `f/F/d/o` boxes) | No | Standalone toggle (`venn.nvim`, `full` tier) |
| `<leader>v` | `vv`, `vl`, `vj`, `vk` | mini.visits select path / label / next / previous | No | Visits namespace |
| `<leader>y` | `yc`, `yy`, `yt` | Yazi cwd / open / toggle | No | Yazi namespace |
| `<leader><Up>`, `<leader><Down>` | `↑`, `↓` | Multicursor skip cursor above / below | No | Only meaningful for multicursor workflow |

### `<localleader>` families

`<localleader>` is `<Space>`. The table below lists buffer/filetype-local namespaces and leaf keys.

| Prefix | Leaf keys | Current meaning | Overrides builtin | Notes |
| --- | --- | --- | --- | --- |
| `<localleader>h` | `hA`, `ha`, `ht`, `hT`, `hr`, `hl`, `hm`, `he`, `hv`, `hV`, `h` | Hurl HTTP runner (all / at cursor / to entry / to end / rerun / last response / toggle split-popup / select env / variables / verbose / visual selection on `h`) | No | Buffer-local in `hurl` buffers (`hurl.nvim`, `full` tier; requires `hurl` CLI) |
| `<localleader>l` | `lf`, `lc`, `lb`, `lF`, `ld`, `ln`, `lp`, `ly`, `lY`, `lm`, `lD` | Markdown link follow, create (`n`/`x`), go back/forward, destroy, next/prev link, yank anchor/file anchor, move source, dead links (`mkdnflow.nvim`) | No | Buffer-local in `markdown` buffers (`full` tier) |
| `<localleader>o` | `og`, `ou`, `or`, `oG` | Markdown TOC generate (GFM), update, remove, goto (`vim-markdown-toc`) | No | Buffer-local in `markdown` buffers (`medium`+; mirrors `<leader>tg`/`tr`/`tu`) |
| `<localleader>p` | `pt`, `ps`, `pf`, `pm`, `pM`, `pe` | Typst live preview / sync / follow / pin / export PDF (`typst`), and Markdown `:MdToPdf` export on `pe` (`markdown`) | No | Buffer-local in `typst` and `markdown` buffers |
| `<localleader>T` | `Tt`, `Tc`, `Tu`, `T=`, `T-`, `Tn`, `Tr`, `TR`, `Ta`, `TF`, `Tv`, `T]`, `T[` | Checkmate todo toggle, check/uncheck, cycle, create, remove, archive, select, metadata | No | Buffer-local in `todo.md` (replaces upstream `<leader>T*`) |
| `<localleader>t` | `ta`, `tA` | Align / clear CSV virtual column spacing (`decisive.nvim`) | No | Buffer-local in CSV/TSV buffers |
| `<localleader>x` | `x` | Toggle Markdown checkbox (`bullets.vim`) | No | Buffer-local in `bullets_enabled_file_types` (replaces upstream `<leader>x`) |

### Buffer-local and conditional mappings

| Scope | Key | Current meaning | Overrides builtin | Notes |
| --- | --- | --- | --- | --- |
| C/C++ interactive docblock | `<M-n>`, `<M-p>` | Jump to next / previous TODO item in generated docblock (`vim-doge`) | No | Dynamically attached and unmapped by [lua/plugins/treesitter/vim-doge.lua](lua/plugins/treesitter/vim-doge.lua) (`doge_buffer_mappings = 1`) |
| CSV/TSV buffer | `<localleader>ta`, `<localleader>tA` | Align / clear virtual column spacing | No | Buffer-local registry entries applied by decisive.nvim on FileType |
| Git conflict buffers | `co`, `ct`, `cb`, `c0`, `[x`, `]x` | Resolve conflict (ours / theirs / both / none) or jump conflicts (`diffs.nvim`) | No | Dynamically attached by [lua/plugins/git/diffs.lua](lua/plugins/git/diffs.lua) only when conflict markers are present |
| `qf`, `help`, `man`, `lspinfo`, transient nofile floats | `q` | Close window | Yes | Buffer-local helper from [lua/user/autocommands.lua](lua/user/autocommands.lua) |
| `qf` buffer | `>`, `<` | Expand / collapse quickfix context lines (`quicker.nvim`) | No | Configured via `keys` in [lua/plugins/quickfix/quicker.lua](lua/plugins/quickfix/quicker.lua) |
| `checkhealth` tab | `q` | Close tab | Yes | Buffer-local helper from [lua/user/autocommands.lua](lua/user/autocommands.lua) with a safe fallback to close the window if it is the last tab |
| Terminal buffers | `<Esc>`, `jk`, `<C-h>`, `<C-j>`, `<C-k>`, `<C-l>`, `<M-n>`, `<M-p>`, `<M-s>`, `<M-r>` | Leave terminal mode, move between windows, cycle/select/rename toggleterm instances | Yes | Buffer-local registry entries from [lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua) applied by [lua/plugins/terminal/toggleterm.lua](lua/plugins/terminal/toggleterm.lua) |
| Typst buffers | `<localleader>pt`, `ps`, `pf`, `pm`, `pM`, `pe` | Toggle live preview, sync/follow cursor, pin/unpin main file, export PDF (`typst-preview.nvim` + `tinymist`) | No | Buffer-local registry entries from [lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua) applied by [lua/plugins/typst/typst-preview.lua](lua/plugins/typst/typst-preview.lua) |
| Markdown buffers | `<localleader>pe`, `<localleader>og`/`ou`/`or`/`oG`, `<localleader>lf`/`lc`/`lb`/`lF`/`ld`/`ln`/`lp`/`ly`/`lY`/`lm`/`lD` | Export PDF (`:MdToPdf`), generate/update/remove/goto TOC (`vim-markdown-toc`), link navigation & management (`mkdnflow.nvim`) | No | Buffer-local registry entries from [lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua) applied on `FileType markdown` |
| Table Mode active buffer | `\|` (`i`), `{\|`, `}\|`, `[\|`, `]\|`, `i\|`, `a\|`, `<localleader>tr`/`tdd`/`tdc`/`tic`/`tiC`/`tfa`/`tfe`/`t?`/`ts` | Auto-align on `\|`, cell motions/textobjs, realign, row/col edit, formulas, sort (`vim-table-mode`) | No | Dynamically attached while Table Mode is active and unmapped on disable via [lua/plugins/markdown/vim-table-mode.lua](lua/plugins/markdown/vim-table-mode.lua) (`table_mode_map_prefix = "<localleader>t"`) |
| Hurl buffers | `<localleader>hA`, `ha`, `ht`, `hT`, `hr`, `hl`, `hm`, `he`, `hv`, `hV`, `h` (`x`) | Run all/entry/to-entry/from-entry HTTP requests, rerun last, toggle verbose/mode, manage env vars (`hurl.nvim`) | No | Buffer-local registry entries from [lua/user/keymap/buffer.lua](lua/user/keymap/buffer.lua) applied on `FileType hurl` (guarded if `hurl` CLI is absent) |
| Venn active buffer | `H`, `J`, `K`, `L` (`n`), `f`, `F`, `d`, `o` (`x`) | Draw ASCII lines and boxes (`venn.nvim`) | Yes | Dynamically attached while Venn drawing mode is active (`:VennToggle` / `<leader>V`) and unmapped on disable via [lua/plugins/edit/venn.lua](lua/plugins/edit/venn.lua) |
| NvimTree buffer | `P`, `<Esc>`, `<C-f>`, `<C-b>`, `<Tab>` | Preview, close preview, preview scroll, smart expand / preview | Mixed | Repo-local additions only; upstream `default_on_attach()` maps are not expanded here |

### Conflict detection workflow

Manual tools currently available in this repo:

1. `just keymap-audit` runs the repo-owned headless audit and prints a report without failing the shell.
2. `just keymap-audit-check` runs the same audit but exits non-zero when duplicate repo registrations or required conflict annotations are missing.
3. `just keymap-docs` reports central mappings that do not appear in the README inventory tables.
4. `just keymap-docs-check` exits non-zero when a central registry or which-key mapping is missing from the README inventory tables.
5. `:KeyAnalyzer <leader>`, `:KeyAnalyzer <C->`, and `:KeyAnalyzer <M->` visualize occupied vs free keys by prefix.
6. `:FzfLua keymaps` shows the runtime keymap list after lazy loading.
7. `:verbose nmap {lhs}`, `:verbose xmap {lhs}`, `:verbose imap {lhs}`, and friends show which mapping currently wins and where it was defined.

Practical limitations:

- [lua/plugins/keymap/key-analyzer.lua](lua/plugins/keymap/key-analyzer.lua) installs `meznaric/key-analyzer.nvim`, but that plugin is an analysis / visualization aid, not an automatic conflict warning system.
- `just keymap-audit` / `just keymap-audit-check` currently focus on repo-internal duplicate registrations that survive startup and lazy loading, plus missing builtin-conflict annotations, reviewed `conflict.note` metadata for builtin-like normal-mode slots, and missing symbol-family metadata for centralized `[` / `]` and `>` / `<` / `=` entries. They still do not try to infer every upstream plugin default mapping.
- `just keymap-docs` / `just keymap-docs-check` currently cover the centralized plain, lazy, buffer, and which-key registries that back the README inventory tables. Plugin-generated or attach-time families that are still documented only at a coarse summary level remain outside that strict coverage.
- Upstream `key-analyzer.nvim` reads mappings via `vim.api.nvim_get_keymap()`, so it does not fully cover built-in families such as `<C-w>` and `z`, and it does not show buffer-local mappings.
- `which-key.nvim` improves discoverability, but it does not validate conflicts or duplicate ownership.
- `just keymap-audit-check` and `just keymap-docs-check` run automatically in CI to catch duplicate repo ownership, missing conflict metadata, and undocumented central mappings.

## Project-local config

This repo also supports project-local configuration through `klen/nvim-config-local`.
The current setup looks for these files in the current working directory and
its parent directories:

- `.nvim.lua`
- `.nvimrc`
- `.exrc`
- `.nvim/nvim.lua`

The default starting point is `.nvim/nvim.lua` in your project root.

Use project-local config when something should only apply to one repository,
such as:

- setting `vim.g.*` globals for Vim plugins
- enabling or disabling repo-specific linters
- adding project-only autocommands, keymaps, or environment tweaks

Typical flow:

1. Run `:ConfigLocalCreate` from the project root to prepare an unsaved
	`.nvim/nvim.lua` buffer.
2. Fill the TODO fields and adjust any defaults for the project.
3. Write the file, then allow it when prompted.

If the file contents or path change later, Neovim will ask you to trust it
again.

Useful commands:

- `:ConfigLocalCreate` to prepare an unsaved `.nvim/nvim.lua` for an empty
	project, including TODO project fields plus header/template, linter,
	formatting, Markdown, and LaTeX defaults
- `:ConfigLocalEdit` to open or create the local config file
- `:ConfigLocalSource` to source the current project config again
- `:ConfigLocalTrust` to mark the current project config as trusted
- `:ConfigLocalDeny` to deny the current project config

Template maintenance:

- Project-local fields are declared in
	[lua/util/project_config.lua](lua/util/project_config.lua).
- When adding a new project-level `vim.g.*` setting, add it to that registry
	with a runtime `default` and, when the generated config should prompt the user,
	a separate `template` TODO value.
- Runtime consumers should read these values with
	`require("util.project_config").get "setting_name"`. `:ConfigLocalCreate`
	renders the template from the same registry.

Example: plugin globals for one project only

```lua
vim.g.tex_flavor = "latex"
vim.g.vim_markdown_folding_disabled = 1
```

Example: repo-specific linter toggles

```lua
vim.g.linters = {
	clangtidy = true,
	cppcheck = false,
	cpplint = false,
}
```

This config is read by [lua/plugins/linter/nvim-lint.lua](lua/plugins/linter/nvim-lint.lua).

Example: arbitrary project-local Lua

```lua
vim.env.CC = "clang"

vim.api.nvim_create_autocmd("FileType", {
	pattern = "markdown",
	callback = function()
		vim.opt_local.wrap = true
		vim.opt_local.spell = true
	end,
})
```

The main tradeoff is flexibility versus discoverability: these files can run
arbitrary Lua or Vimscript, which makes them powerful, but they do not have the
schema validation and completion that more structured project-local config
systems provide.

## Project debugging

Run `:DebugConfigCreate` from a project root and select a template in
[templates/debug](templates/debug). `Empty` prepares JSONC skeletons; the
other choices cover C, C++, Python, Rust, Go, JavaScript, TypeScript, Lua,
Ruby, and Bash. Check each template's defaults before saving:

- C/C++ offer GDB or CodeLLDB with a CMake build task; set the actual
	executable and build directory. Rust uses CodeLLDB and `cargo build`; set the binary name in
	`target/debug`. Go uses Delve and expects a Go package at the project root.
- Python uses `debugpy` with two templates: an auto-venv config (omits `python`/`pythonPath` so `nvim-dap-python` dynamically resolves `VIRTUAL_ENV`, `CONDA_PREFIX`, `:VenvSelect`, or local `.venv`/`venv`) and an explicit `${workspaceFolder}/.venv/bin/python` entry. JavaScript runs the current file with Node.js;
	TypeScript additionally needs `tsx` installed in the project
	(`npm install --save-dev tsx`). These are Node scripts, not browser configs.
- Lua has separate templates: `Lua (standalone / Lua 5.3)` launches the
	current file with `lua5.3` and the local Lua debugger; change the interpreter
	to a supported Lua 5.1-5.3 or LuaJIT if needed (not Lua 5.4/5.5). `Lua
	(Neovim / OSV attach)` instead connects to another Neovim instance running
	`:lua require("osv").launch({port = 8086})`; it does not start a Lua script.
	Ruby runs the current file through `rdbg` (install the Ruby `debug` gem).
	Bash uses the Mason-provided bash-debug-adapter and bashdb; it also needs
	`bash`, `cat`, `mkfifo`, and `pkill` on `PATH`.

New launch templates pause at entry without a breakpoint when supported:
GDB uses `stopAtBeginningOfMainSubprogram`, while CodeLLDB, Python, Go,
Node.js, and standalone Lua use `stopOnEntry`. Bash's adapter has no supported entry
pause setting. Neovim Lua and Ruby use attach configurations, so they cannot
generally guarantee a pause before the target starts running. Existing project
`.vscode/launch.json` files are not changed when templates are updated.

Mason is configured to install debugpy, CodeLLDB, Delve, js-debug-adapter,
and bash-debug-adapter; the standalone Lua debugger is built by lazy.nvim
with npm. GDB, Node.js, Cargo, Go, Ruby/debug, and shell tools
must be available separately. Both
`.vscode/launch.json` and `.vscode/tasks.json` are prepared as unsaved buffers:
the command opens `launch.json`, and you can switch to the `tasks.json` buffer
to edit it before `:write` on each file. Canceling the selection creates
nothing; existing files and unsaved drafts are not overwritten. nvim-dap reads
launch configurations and Overseer reads tasks from this fixed directory;
`.nvim/nvim.lua` remains for trusted project-local Lua settings.

## Custom commands

In addition to plugin commands, this config exposes several repo-owned workflow commands:

- `:MdToPdf[!] [auto|typst|chromium]` — export the current Markdown buffer to PDF via Typst or headless Chromium (bang `!` skips opening the generated PDF; also bound to `<localleader>pe` in Markdown buffers).
- `:CMakeKits scan|list|edit|select [--verbose] [--rescan] [--build-type [name]]` — scan `PATH` for C/C++ compilers, manage local `CMakeKits.json`, and select active kits for `cmake-tools.nvim`.
- `:Template` (alias for `:EsqueletoInsert`, alongside `:EsqueletoNew`) — manually insert a file skeleton from [templates/esqueleto](templates/esqueleto) (C, C++, Python, Rust, Lua, CMake, Shell) and link with `:AddHeader` where applicable.
- `:PasteImg` (alias for `:PasteImage`) — paste a clipboard image into the document via `img-clip.nvim`, respecting project-local paths/settings.
- `:AddHeader` — insert or update a file license/author header via `vim-header`, reading per-project metadata from [lua/util/project_config.lua](lua/util/project_config.lua).
- `:ProfileInfo` / `:ProfileSet <minimum|medium|full>` — inspect or switch the active performance profile tier.
- `:ConfigLocalCreate` / `:DebugConfigCreate` — scaffold `.nvim/nvim.lua` or `.vscode/{launch,tasks}.json` templates.
- `:EnvInfo` — inspect runtime versions, detected frontend, tool availability, and backend status.
- `:CleanLogs[!]` — truncate Neovim state and LSP log files in place (add `!` to delete them).
- `:ColorschemePicker` — pick a registered colorscheme with live preview.
- `:BufCloseMenu` / `:BufCloseOutsideCwd` — open batch buffer-close menu or close buffers outside the current working directory.
- `:FormatDisable[!]` / `:FormatEnable` — toggle `conform.nvim` format-on-save globally or for the current buffer (`!`).
- `:VennToggle` — toggle buffer-local ASCII diagram drawing mode (`venn.nvim`, also bound to `<leader>V`).

## Just recipes

Run `just` (or `just --list`) to inspect all available tasks in [justfile](justfile):

| Category | Recipes | Purpose |
| --- | --- | --- |
| External configs | `install-kitty`, `install-ghostty`, `install-alacritty`, `install-wezterm`, `install-neovide` | Install platform-specific terminal/GUI configs from `external/` |
| Format & static checks | `stylua`, `stylua-check`, `shellcheck`, `lua-check` | Format/verify Lua (`stylua`), lint `scripts/*.sh` (`shellcheck`), run LuaLS static check (`lua-language-server --check`) |
| Keymap & health checks | `keymap-audit`, `keymap-audit-check`, `keymap-docs`, `keymap-docs-check`, `health-check`, `colorscheme-check`, `session-check`, `link-check` | Audit keymap conflicts & README coverage, run headless `:checkhealth`, test all colorschemes, run session regression suites, verify plugin URLs |
| Profiles & performance | `profile-smoke`, `profile-smoke-current`, `startuptime` | Smoke-test `minimum`/`medium`/`full` tiers and measure headless `--startuptime` baseline |
| Plugin lifecycle | `install`, `clean`, `sync`, `update`, `restore` | Headless `lazy.nvim` plugin management (accept optional plugin names) |
| Bootstrap & maintenance | `bootstrap`, `bootstrap-lazy`, `bootstrap-treesitter`, `bootstrap-mason`, `bootstrap-smoke`, `bootstrap-info`, `treesitter-audit`, `treesitter-clean`, `clean-logs`, `update-vscode-unicode-data` | Headless setup/smoke verification, parser auditing/cleanup, log cleanup, and regenerating Unicode data |

## Notes

- This is a personal config repo, not a polished distribution.
- The code is a more reliable source of truth than old documentation copied from upstream templates.
- `lazy-lock.json` is ignored in git, so plugin versions are always latest (if break, should be fixed ASAP).
