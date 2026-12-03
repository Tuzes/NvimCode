local M={}
function M.resolve(name)
  local path=require('nvimcode').options.tools[name]
  if path then
    if vim.fn.executable(path)==1 then return path end
    vim.notify('Invalid tools.'..name..': '..path,vim.log.levels.WARN)
    return
  end
  for _,exe in ipairs(name=='fd' and {'fd','fdfind'} or {name}) do
    local found=vim.fn.exepath(exe)
    if found~='' then return found end
  end
end
return M
