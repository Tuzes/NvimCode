local M = {}
M.defaults = {
  tools = {},
  keys = { save = '<C-s>', find = '<C-f>', grep = '<C-S-f>', files = '<C-p>', grep_fallback = '<leader>F' },
}
function M.resolve(opts)
  vim.validate('opts', opts, 'table')
  for section, entries in pairs(opts) do
    assert(M.defaults[section], 'unknown option ' .. section)
    vim.validate(section, entries, 'table')
    for key, value in pairs(entries) do
      local valid = section == 'tools' and (key == 'rg' or key == 'fd') or M.defaults[section][key]
      assert(valid, 'unknown option ' .. section .. '.' .. key)
      vim.validate(section .. '.' .. key, value, 'string')
    end
  end
  return vim.tbl_deep_extend('force', vim.deepcopy(M.defaults), opts)
end
return M
