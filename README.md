# man.nvim

Discover, preview, and open local man pages with Telescope or mini.pick. Entries come from `apropos .`, and selections open through Neovim's built-in `:Man` command.

The plugin requires `apropos`, at least one supported picker, and a populated man-page database.

## Installation

### Telescope

```lua
{
  'moniquelive/man.nvim',
  dependencies = {
    'nvim-telescope/telescope.nvim',
  },
  config = function()
    require('man_nvim').setup({ picker = 'telescope' })
  end,
}
```

Use `:Telescope man` or:

```lua
require('telescope').extensions.man.man()
```

### mini.pick

```lua
{
  'moniquelive/man.nvim',
  dependencies = {
    'nvim-mini/mini.pick',
  },
  config = function()
    require('mini.pick').setup()
    require('man_nvim').setup({ picker = 'mini' })
  end,
}
```

Use `:Pick man` or:

```lua
require('man_nvim').picker()
```

### Both Pickers

When both picker plugins are installed, explicitly select the backend used by the generic Lua entry point:

```lua
require('mini.pick').setup()
require('man_nvim').setup({ picker = 'mini' }) -- or 'telescope'
```

Setup registers both backend-specific commands:

```vim
:Pick man
:Telescope man
```

The `picker` setting only controls `require('man_nvim').picker()`. When exactly one backend is installed, setup detects it automatically. Setup reports an error when both are installed without an explicit selection.

## Usage

Entries are sorted by man section and keep section labels in their searchable text. Use queries like `3 printf` to narrow by section and name.

Prefix a prompt term with `-` to exclude matching entries:

```text
format -tcl
format -tcl -tk
```

Negative terms follow Neovim's `ignorecase` and `smartcase` settings in both backends. Positive matching remains native to the selected picker.

## Mappings

Both pickers provide these mappings:

| Mapping | Command |
| --- | --- |
| `<CR>` | `:vertical Man {section} {name}` |
| `<C-x>` | `:Man {section} {name}` |
| `<C-v>` | `:vertical Man {section} {name}` |
| `<C-t>` | `:tab Man {section} {name}` |

Telescope closes its picker before opening the man page. mini.pick captures its target window and runs `:Man` there, then focuses the resulting man window.

Aliases reported by `apropos` remain individually searchable but open their canonical page.

## Picker Options

Options passed to the generic Lua entry point are forwarded to the configured backend:

```lua
require('man_nvim').picker({
  -- Telescope options, or mini.pick options for the selected backend.
})
```

Backend-specific calls accept their native options:

```lua
require('telescope').extensions.man.man({ layout_strategy = 'vertical' })

require('mini.pick').registry.man({
  window = { config = { border = 'double' } },
})
```

Pass a custom apropos command with `apropos_cmd`:

```lua
require('man_nvim').picker({ apropos_cmd = { 'apropos', '.' } })
```

The Lua module is `man_nvim`, not `man`, to avoid shadowing Neovim's built-in `require('man')`, which `:Man` depends on.

## Testing

Run the Plenary test suite with:

```sh
make test
```
