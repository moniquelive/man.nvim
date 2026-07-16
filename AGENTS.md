# AGENTS.md

## Project State
- `man.nvim` is a Neovim man-page discovery picker supporting Telescope and mini.pick from one `main` branch.
- The plugin module is `man_nvim`, not `man`, because `lua/man/init.lua` would shadow Neovim's built-in `require('man')` used by `:Man`.
- `lua/man_nvim/core.lua` owns apropos execution and parsing, aliases, section sorting and labels, shared filter rules, command construction, and preview content.
- `lua/man_nvim/pickers/telescope.lua` and `lua/man_nvim/pickers/mini.lua` own backend matching, mappings, async picker updates, and window behavior.

## Commands
- Run tests with `make test`; it starts Neovim headless through `lua/tests/minimal.lua` and Plenary's test harness.
- Format Lua with StyLua using `.stylua.toml`: 2-space indents, Unix endings, `AutoPreferSingle`, sorted requires, `column_width = 100`.

## Implementation Notes
- `lua/telescope/_extensions/man.lua` exports `:Telescope man`; the mini adapter registers `:Pick man` through `require('mini.pick').registry.man`.
- Picker items come from `apropos .`; parser tests should cover noisy `makewhatis:` output, aliases, section sorting, and `:Man` command construction before UI behavior.
- Keep selection delegated to Neovim's `:Man` command so built-in man buffers, mappings, and navigation stay intact.
- Keep section discoverability in item text and sorting rather than adding unselectable header items.
- Keep negative-filter token parsing and case rules shared, but preserve adapter-specific matching because Telescope and mini.pick expose different APIs.
- When both picker backends are installed, require an explicit `picker = 'mini'` or `picker = 'telescope'` setting for the generic Lua entry point.
