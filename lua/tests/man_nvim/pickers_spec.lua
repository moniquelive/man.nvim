local assert = require('luassert')
local core = require('man_nvim.core')
local mini = require('man_nvim.pickers.mini')
local telescope = require('man_nvim.pickers.telescope')

local eq = assert.are.same

local function with_options(options, fn)
  local original = {}
  for name, value in pairs(options) do
    original[name] = vim.o[name]
    vim.o[name] = value
  end

  local ok, err = pcall(fn)
  for name, value in pairs(original) do
    vim.o[name] = value
  end
  if not ok then error(err) end
end

describe('man.nvim picker adapters', function()
  it('filters mini.pick negative terms against all items', function()
    local stritems = {
      'printf - output',
      'format(ntcl) - Tcl format',
      'format(tk) - Tk format',
      'format(1) - file formatter',
    }

    eq({ 4 }, mini.match(stritems, { 2 }, vim.fn.split('format -tcl -tk', [[\zs]])))
  end)

  it('smartcases mini.pick positive and negative terms', function()
    with_options({ ignorecase = true, smartcase = true }, function()
      local stritems = {
        'Format(1) - file formatter',
        'format(ntcl) - Tcl format',
        'format(n) - tcl format',
      }

      eq({ 1 }, mini.match(stritems, { 1, 2, 3 }, vim.fn.split('format -tcl', [[\zs]])))
      eq({ 1, 3 }, mini.match(stritems, { 1, 2, 3 }, vim.fn.split('format -Tcl', [[\zs]])))
    end)
  end)

  it('delegates Telescope sorting with only positive terms', function()
    local seen_prompt
    local sorter = telescope.filter_sorter({
      scoring_function = function(_, prompt)
        seen_prompt = prompt
        return 1
      end,
      highlighter = function(_, prompt) return { prompt } end,
    })

    eq(1, sorter:scoring_function('format -tcl output', 'format(1) - output'))
    eq('format output', seen_prompt)
    eq({ 'format output' }, sorter:highlighter('format -tcl output', 'format(1) - output'))
    eq(-1, sorter:scoring_function('format -tcl output', 'format(ntcl) - tcl output'))
  end)

  it('loads mini.pick items asynchronously and opens in its target window', function()
    local pick = require('mini.pick')
    local original_get_apropos = core.get_apropos
    local original_open_man = core.open_man
    local original_start = pick.start
    local original_get_state = pick.get_picker_state
    local original_set_items = pick.set_picker_items
    local callback, command, received_items, source, opened
    local target = vim.api.nvim_get_current_win()

    core.get_apropos = function(on_response, apropos_cmd)
      callback, command = on_response, apropos_cmd
      return { kill = function() end }
    end
    core.open_man = function(item, modifier, win) opened = { item.ref, modifier, win } end
    pick.start = function(opts)
      source = opts.source
      return 'started'
    end
    pick.get_picker_state = function() return { windows = { main = 17, target = target } } end
    pick.set_picker_items = function(items) received_items = items end

    local ok, err = pcall(function()
      eq('started', mini.pick({ apropos_cmd = { 'fake', '.' } }))
      source.items()
      eq({ 'fake', '.' }, command)
      callback(nil, 'printf(3) - formatted output\n')
      eq('printf(3)', received_items[1].ref)
      source.choose(received_items[1])
      eq({ 'printf(3)', 'vertical ', target }, opened)
    end)

    core.get_apropos = original_get_apropos
    core.open_man = original_open_man
    pick.start = original_start
    pick.get_picker_state = original_get_state
    pick.set_picker_items = original_set_items
    if not ok then error(err) end
  end)
end)
