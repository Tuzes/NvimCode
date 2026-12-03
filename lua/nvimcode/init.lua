local config = require('nvimcode.config')
local M = { options = config.resolve({}) }
function M.setup(opts)
  M.options = config.resolve(opts or {})
  return M.options
end
return M
