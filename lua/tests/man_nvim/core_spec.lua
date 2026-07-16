local assert = require('luassert')
local core = require('man_nvim.core')

local eq = assert.are.same
local isnil = assert.is.Nil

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

describe('man.nvim core', function()
  it(
    'parses apropos entries and aliases',
    function()
      eq({
        aliases = {
          { name = 'builtin', section = '1', ref = 'builtin(1)' },
          { name = '!', section = '1', ref = '!(1)' },
          { name = '[', section = '1', ref = '[(1)' },
        },
        description = 'shell built-in commands',
        primary = { name = 'builtin', section = '1', ref = 'builtin(1)' },
      }, core.parse_line('builtin(1), !(1), [(1) - shell built-in commands'))
    end
  )

  it('ignores noisy apropos output', function()
    isnil(core.parse_line('makewhatis: /usr/share/man/foo.1: No such file or directory'))
    isnil(core.parse_line('not a man page'))
  end)

  it('expands aliases, removes duplicates, and sorts sections', function()
    local items = core.make_items_from_body(table.concat({
      'format(n) - Tcl format',
      'printf(3) - formatted output library function',
      'makewhatis: noisy diagnostic',
      'builtin(1), !(1) - shell built-in commands',
      'printf(1) - formatted output command',
      'printf(1) - duplicate',
      'printf(3p) - POSIX formatted output',
    }, '\n'))

    eq(
      { '!(1)', 'builtin(1)', 'printf(1)', 'printf(3)', 'printf(3p)', 'format(n)' },
      vim.tbl_map(function(item) return item.ref end, items)
    )
    eq('builtin(1)', items[1].target_ref)
    eq('[1 User commands] !(1) - shell built-in commands', items[1].text)
  end)

  it('constructs Man commands for canonical alias targets', function()
    local alias = { name = '!', section = '1', target_name = 'builtin', target_section = '1' }
    eq('Man 1 builtin', core.make_man_command(alias))
    eq('vertical Man 1 builtin', core.make_man_command(alias, 'vertical '))
    eq('tab Man 1 builtin', core.make_man_command(alias, 'tab '))
  end)

  it('parses shared positive and negative filter tokens', function()
    eq({
      positive_prompt = 'format output',
      negatives = { 'tcl', 'tk' },
    }, core.parse_filter_query('format -tcl output -tk'))
    eq({
      positive_prompt = 'printf',
      negatives = { 'tcl' },
    }, core.parse_filter_query(vim.fn.split('printf -tcl', [[\zs]])))
  end)

  it('applies Vim smartcase to shared negative terms', function()
    with_options({ ignorecase = true, smartcase = true }, function()
      eq(false, core.matches_filter_query('format(ntcl) - Tcl format', 'format -tcl'))
      eq(false, core.matches_filter_query('format(n) - tcl format', 'format -tcl'))
      eq(false, core.matches_filter_query('format(ntcl) - Tcl format', 'format -Tcl'))
      eq(true, core.matches_filter_query('format(n) - tcl format', 'format -Tcl'))
    end)
  end)

  it('builds shared preview content for aliases', function()
    local item = core.make_items({ 'builtin(1), !(1) - shell built-in commands' })[1]
    local lines = core.preview_lines(item)
    eq('!(1)', lines[1])
    eq('Opens: builtin(1)', lines[7])
    eq('  <CR>  :vertical Man 1 builtin', lines[10])
  end)

  it('runs apropos asynchronously and tolerates diagnostic output', function()
    local original_system = vim.system
    local received_command, response
    vim.system = function(command, opts, callback)
      received_command = command
      eq({ text = true }, opts)
      callback({ code = 1, stdout = 'printf(1) - output\n', stderr = 'makewhatis warning' })
      return { kill = function() end }
    end

    local ok, err = pcall(function()
      core.get_apropos(
        function(response_err, body) response = { response_err, body } end,
        { 'fake' }
      )
      eq(true, vim.wait(1000, function() return response ~= nil end))
      eq({ 'fake' }, received_command)
      eq({ nil, 'printf(1) - output\n' }, response)
    end)
    vim.system = original_system
    if not ok then error(err) end
  end)

  it('opens Man in a supplied target window', function()
    local original_win = vim.api.nvim_get_current_win()
    vim.cmd('new')
    local target = vim.api.nvim_get_current_win()
    vim.api.nvim_set_current_win(original_win)
    local original_cmd = vim.cmd
    local command, command_win
    vim.cmd = function(value)
      command = value
      command_win = vim.api.nvim_get_current_win()
    end

    local ok, err = pcall(function()
      core.open_man({ name = 'printf', section = '3' }, 'vertical ', target)
      eq(true, vim.wait(1000, function() return command ~= nil end))
      eq('vertical Man 3 printf', command)
      eq(target, command_win)
      eq(target, vim.api.nvim_get_current_win())
    end)
    vim.cmd = original_cmd
    if vim.api.nvim_win_is_valid(target) then vim.api.nvim_win_close(target, true) end
    if vim.api.nvim_win_is_valid(original_win) then vim.api.nvim_set_current_win(original_win) end
    if not ok then error(err) end
  end)
end)
