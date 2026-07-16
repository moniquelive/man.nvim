local assert = require('luassert')
local man_nvim = require('man_nvim')

local eq = assert.are.same

describe('man.nvim', function()
  it('preserves branch compatibility exports', function()
    eq({
      positive_query = { 'p', 'r', 'i', 'n', 't', 'f' },
      negatives = { 'tcl' },
    }, man_nvim.parse_filter_query(vim.fn.split('printf -tcl', [[\zs]])))

    local original_systemlist = vim.fn.systemlist
    local received_command
    vim.fn.systemlist = function(command)
      received_command = command
      return { 'printf(1) - formatted output' }
    end
    local ok, items = pcall(man_nvim.get_apropos_items, { 'fake', '.' })
    vim.fn.systemlist = original_systemlist
    if not ok then error(items) end

    eq({ 'fake', '.' }, received_command)
    eq('printf(1)', items[1].ref)
  end)

  it('requires an explicit picker when both backends are installed', function()
    assert.has_error(
      function() man_nvim.setup() end,
      "man.nvim found both picker backends; configure picker = 'mini' or picker = 'telescope'"
    )
  end)

  it('registers both backend-specific commands', function()
    man_nvim.setup({ picker = 'mini' })
    eq('function', type(require('mini.pick').registry.man))
    eq('function', type(require('telescope').extensions.man.man))
    eq(2, vim.fn.exists(':Pick'))
    eq(2, vim.fn.exists(':Telescope'))
  end)

  it('dispatches generic picker options to the configured backend', function()
    man_nvim.setup({ picker = 'telescope' })
    local adapter = require('man_nvim.pickers.telescope')
    local original_pick = adapter.pick
    local received
    adapter.pick = function(opts)
      received = opts
      return 'picked'
    end

    local ok, result = pcall(man_nvim.picker, { layout_strategy = 'vertical' })
    adapter.pick = original_pick
    if not ok then error(result) end

    eq('picked', result)
    eq({ layout_strategy = 'vertical' }, received)
  end)

  it('rejects unknown pickers', function()
    assert.has_error(
      function() man_nvim.setup({ picker = 'unknown' }) end,
      "man.nvim picker must be 'mini' or 'telescope'"
    )
  end)
end)
