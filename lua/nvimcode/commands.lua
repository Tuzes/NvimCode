local M={}
function M.save_current()
  local ws=require('nvimcode.workspace').tabs[vim.api.nvim_get_current_tabpage()]
  if ws then vim.api.nvim_win_call(ws.center,function() vim.cmd.write() end) end
end
function M.save_all()
  for _,buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].buftype=='' and vim.bo[buf].modified then
      vim.api.nvim_buf_call(buf,function() vim.cmd.write() end)
    end
  end
end
function M.quit(mode)
  if mode=='write' then M.save_all() end
  local workspace=require('nvimcode.workspace')
  for _,ws in pairs(workspace.tabs) do require('nvimcode.history').save(ws,mode=='discard') end
  workspace.exiting=true
  vim.cmd('qa!')
end
function M.install()
  local commands={qqq='NvimCodeQuit',wqqq='NvimCodeWriteQuit',save='NvimCodeSaveAll',find='NvimCodeGrep'}
  -- Match the complete Ex command at submission, preserving native commands
  -- with arguments and allowing the leading bang in :!qqq!.
  vim.keymap.set('c','<CR>',function()
    local ws=require('nvimcode.workspace').tabs[vim.api.nvim_get_current_tabpage()]
    if ws and vim.fn.getcmdtype()==':' then
      local line=vim.trim(vim.fn.getcmdline())
      local target=commands[line]
      if line=='qqq!' or line=='!qqq!' then target='NvimCodeDiscardQuit' end
      if target then return '<C-U>'..target..'<CR>' end
    end
    return '<CR>'
  end,{expr=true})
  local api=vim.api
  api.nvim_create_user_command('NvimCodeQuit',function() M.quit('keep') end,{})
  api.nvim_create_user_command('NvimCodeDiscardQuit',function() M.quit('discard') end,{})
  api.nvim_create_user_command('NvimCodeWriteQuit',function() M.quit('write') end,{})
  api.nvim_create_user_command('NvimCodeSaveAll',M.save_all,{})
  api.nvim_create_user_command('NvimCodeSave',M.save_current,{})
end
return M
