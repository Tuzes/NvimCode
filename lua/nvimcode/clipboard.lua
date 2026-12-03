local M = {}
function M.copy_path(path)
  if vim.fn.has('clipboard') == 1 then
    local ok, result = pcall(vim.fn.setreg,'+',path,'v')
    if ok and result == 0 then vim.notify('Copied '..path); return true end
  end
  vim.notify('Clipboard unavailable. :checkhealth vim.provider\n'..path,vim.log.levels.WARN)
  return false
end
return M
