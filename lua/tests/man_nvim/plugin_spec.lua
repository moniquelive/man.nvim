local assert = require('luassert')
local man_nvim = require('man_nvim')

local eq = assert.are.same

describe('man.nvim', function()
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
