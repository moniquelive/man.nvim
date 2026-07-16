local core = require('man_nvim.core')

local M = {}

local default_man_modifier = 'vertical '

M.entry_maker = function(item) return { value = item, display = item.text, ordinal = item.text } end

M.filter_sorter = function(sorter)
  local Sorter = require('telescope.sorters').Sorter
  local opts = {
    scoring_function = function(_, prompt, line, entry, cb_add, cb_filter)
      local parsed = core.parse_filter_query(prompt)
      if not core.matches_filter_query(line, parsed) then return -1 end
      return sorter:scoring_function(parsed.positive_prompt, line, entry, cb_add, cb_filter)
    end,
  }

  if sorter.highlighter then
    opts.highlighter = function(_, prompt, display)
      return sorter:highlighter(core.parse_filter_query(prompt).positive_prompt, display)
    end
  end

  return Sorter:new(opts)
end

M.pick = function(opts)
  opts = vim.deepcopy(opts or {})

  local action_state = require('telescope.actions.state')
  local actions = require('telescope.actions')
  local conf = require('telescope.config').values
  local finders = require('telescope.finders')
  local pickers = require('telescope.pickers')
  local previewers = require('telescope.previewers')

  local entry_maker = opts.entry_maker or M.entry_maker
  local choose = function(prompt_bufnr, modifier)
    local entry = action_state.get_selected_entry()
    actions.close(prompt_bufnr)
    if entry then core.open_man(entry.value, modifier or default_man_modifier) end
  end
  local attach_mappings = function(prompt_bufnr, map)
    actions.select_default:replace(function() choose(prompt_bufnr) end)

    vim
      .iter({
        { '<C-x>', '' },
        { '<C-v>', 'vertical ' },
        { '<C-t>', 'tab ' },
      })
      :each(function(spec)
        local lhs, modifier = spec[1], spec[2]
        local action = function() choose(prompt_bufnr, modifier) end
        map('i', lhs, action)
        map('n', lhs, action)
      end)

    return true
  end

  local picker = pickers.new(opts, {
    prompt_title = 'Man pages',
    finder = opts.finder or finders.new_table({ results = {}, entry_maker = entry_maker }),
    previewer = previewers.new_buffer_previewer({
      title = opts.preview_title or 'Man page',
      define_preview = function(self, entry) core.preview(self.state.bufnr, entry and entry.value) end,
    }),
    sorter = M.filter_sorter(opts.sorter or conf.generic_sorter(opts)),
    attach_mappings = attach_mappings,
  })

  picker:find()
  if opts.finder then return picker end

  local request
  request = core.get_apropos(function(err, body)
    request = nil
    if not vim.api.nvim_buf_is_valid(picker.prompt_bufnr or -1) then return end
    if err then
      vim.notify('Failed to load man apropos database: ' .. err, vim.log.levels.ERROR)
      return
    end

    picker:refresh(
      finders.new_table({ results = core.make_items_from_body(body), entry_maker = entry_maker }),
      { reset_prompt = false }
    )
  end, opts.apropos_cmd)

  vim.api.nvim_create_autocmd('BufWipeout', {
    buffer = picker.prompt_bufnr,
    once = true,
    callback = function()
      if request then pcall(request.kill, request, 15) end
    end,
  })

  return picker
end

return M
