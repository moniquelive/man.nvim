local telescope = require('telescope')

return telescope.register_extension({
  exports = {
    man = function(opts) return require('man_nvim.pickers.telescope').pick(opts) end,
  },
})
