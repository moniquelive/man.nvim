local core = require('man_nvim.core')

local M = { apropos_cmd = core.apropos_cmd }

local config = { picker = nil }
local picker_modules = {
  mini = 'mini.pick',
  telescope = 'telescope',
}

local function is_available(module)
  local ok, result = pcall(require, module)
  if ok then return true end
  if tostring(result):find("module '" .. module .. "' not found", 1, true) then return false end
  error(result, 0)
end

local function resolve_picker()
  if config.picker then return config.picker end

  local has_mini = is_available(picker_modules.mini)
  local has_telescope = is_available(picker_modules.telescope)
  if has_mini and has_telescope then
    error("man.nvim found both picker backends; configure picker = 'mini' or picker = 'telescope'")
  end
  if has_mini then return 'mini' end
  if has_telescope then return 'telescope' end
  error('man.nvim requires mini.pick or telescope.nvim')
end

M.section_label = core.section_label
M.parse_line = core.parse_line
M.make_items = core.make_items
M.make_items_from_body = core.make_items_from_body
M.make_man_command = core.make_man_command
M.open_man = core.open_man
M.parse_filter_prompt = core.parse_filter_query
M.matches_filter_prompt = core.matches_filter_query
M.preview_lines = core.preview_lines
M.preview = core.preview

M.get_apropos = function(on_response, command)
  return core.get_apropos(on_response, command or M.apropos_cmd)
end

M.get_apropos_items = function(command)
  return core.make_items(vim.fn.systemlist(command or M.apropos_cmd))
end

M.parse_filter_query = function(query)
  local parsed = core.parse_filter_query(query)
  return {
    positive_query = vim.fn.split(parsed.positive_prompt, [[\zs]]),
    negatives = parsed.negatives,
  }
end

M.entry_maker = function(...) return require('man_nvim.pickers.telescope').entry_maker(...) end
M.filter_sorter = function(...) return require('man_nvim.pickers.telescope').filter_sorter(...) end
M.match = function(...) return require('man_nvim.pickers.mini').match(...) end
M.show = function(...) return require('man_nvim.pickers.mini').show(...) end

M.picker = function(opts) return require('man_nvim.pickers.' .. resolve_picker()).pick(opts) end

M.setup = function(opts)
  opts = opts or {}
  if opts.picker ~= nil and picker_modules[opts.picker] == nil then
    error("man.nvim picker must be 'mini' or 'telescope'")
  end
  if opts.picker ~= nil and not is_available(picker_modules[opts.picker]) then
    error('man.nvim configured picker is not available: ' .. opts.picker)
  end

  config.picker = opts.picker
  config.picker = resolve_picker()

  if is_available(picker_modules.mini) then require('man_nvim.pickers.mini').register() end
  if is_available(picker_modules.telescope) then require('telescope').load_extension('man') end
end

return M
