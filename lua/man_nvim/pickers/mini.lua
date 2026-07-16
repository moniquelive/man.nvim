local core = require('man_nvim.core')

local M = {}

local default_man_modifier = 'vertical '

local function prompt_chars(prompt) return vim.fn.split(prompt, [[\zs]]) end

local function lower_list(list) return vim.iter(list):map(vim.fn.tolower):totable() end

M.match = function(stritems, inds, query)
  local pick = require('mini.pick')
  local parsed = core.parse_filter_query(query)
  if #parsed.negatives == 0 then return pick.default_match(stritems, inds, query) end

  local positive_query = prompt_chars(parsed.positive_prompt)
  local match_stritems = stritems
  if core.query_uses_ignorecase(positive_query) then
    positive_query = lower_list(positive_query)
    match_stritems = lower_list(stritems)
  end

  local filtered_inds = {}
  for ind, stritem in ipairs(stritems) do
    if core.matches_filter_query(stritem, parsed) then filtered_inds[#filtered_inds + 1] = ind end
  end

  if #positive_query == 0 then return filtered_inds end
  return pick.default_match(match_stritems, filtered_inds, positive_query)
end

M.show = function(bufnr, items, query)
  local pick = require('mini.pick')
  local parsed = core.parse_filter_query(query)
  if #parsed.negatives == 0 then return pick.default_show(bufnr, items, query) end
  return pick.default_show(bufnr, items, prompt_chars(parsed.positive_prompt))
end

M.pick = function(opts)
  local pick = require('mini.pick')
  if _G.MiniPick ~= pick then
    error("man.nvim requires require('mini.pick').setup() before using the mini picker")
  end

  opts = vim.deepcopy(opts or {})
  local apropos_cmd = opts.apropos_cmd
  opts.apropos_cmd = nil

  local choose = function(item, modifier)
    if not item then return end
    local state = pick.get_picker_state()
    local target = state and state.windows and state.windows.target
    core.open_man(item, modifier or default_man_modifier, target)
  end
  local map_open = function(char, modifier)
    return {
      char = char,
      func = function()
        choose(pick.get_picker_matches().current, modifier)
        return true
      end,
    }
  end

  opts = vim.tbl_deep_extend('force', {
    mappings = {
      choose_in_split = '',
      choose_in_tabpage = '',
      choose_in_vsplit = '',
      mark = '<M-x>',
      open_in_split = map_open('<C-x>', ''),
      open_in_tabpage = map_open('<C-t>', 'tab '),
      open_in_vsplit = map_open('<C-v>', 'vertical '),
    },
    source = {
      name = 'Man pages',
      items = function()
        local state = pick.get_picker_state()
        local picker_win = state and state.windows.main
        local request

        request = core.get_apropos(function(err, body)
          request = nil
          local current = pick.get_picker_state()
          if not current or current.windows.main ~= picker_win then return end
          if err then
            vim.notify('Failed to load man apropos database: ' .. err, vim.log.levels.ERROR)
            pick.set_picker_items({})
            return
          end
          pick.set_picker_items(core.make_items_from_body(body))
        end, apropos_cmd)

        vim.api.nvim_create_autocmd('User', {
          pattern = 'MiniPickStop',
          once = true,
          callback = function()
            if request then pcall(request.kill, request, 15) end
          end,
        })
      end,
      preview = core.preview,
      match = M.match,
      show = M.show,
      choose = choose,
    },
  }, opts)

  return pick.start(opts)
end

M.register = function()
  require('mini.pick').registry.man = function(local_opts) return M.pick(local_opts) end
end

return M
