local api=vim.api
local process=require('nvimcode.search.process')
local tools=require('nvimcode.tools')
local M={}
function M.find(ws,query,callback)
  process.cancel(ws,'files')
  local fd=tools.resolve('fd')
  local argv
  if fd then argv={fd,'--type','f','--print0','--color','never','--ignore-case','--fixed-strings','--',query,'.'}
  else
    local rg=tools.resolve('rg')
    if not rg then callback({},'Configure tools.fd or tools.rg'); return end
    argv={rg,'--no-config','--files','--null','--','.'}
  end
  local items={}
  local needle=vim.fn.tolower(query)
  process.start(ws,'files',argv,'\0',{records=function(records)
    for _,path in ipairs(records) do
      if fd or vim.fn.tolower(vim.fs.basename(path)):find(needle,1,true) then
        table.insert(items,(path:gsub('^%./','')))
      end
    end
  end,done=function(code,err)
    table.sort(items)
    callback(items,code~=0 and err or nil)
  end})
end
function M.accept(ws,name)
  return require('nvimcode.documents').open_target(ws,{path=vim.fs.joinpath(ws.root,name)})
end
function M.start(ws)
  local origin=api.nvim_get_current_win()
  local submitted
  local prompt
  local picker=require('nvimcode.ui.picker').open(ws,function() prompt.close(true) end)
  prompt=require('nvimcode.ui.query').open({anchor=ws.center,title='Find file',step=picker.step,
    change=function(q)
      if submitted==q then return end
      submitted=nil
      process.cancel(ws,'files')
      picker.index=1
      picker.render({},'Enter to search')
    end,
    submit=function(q)
      if submitted==q then return picker.selected()~=nil end
      submitted=q
      picker.render({},'Searching…')
      M.find(ws,q,picker.render)
      return false
    end,
    finish=function(accept)
      process.cancel(ws,'files')
      if api.nvim_win_is_valid(picker.win) then api.nvim_win_close(picker.win,true) end
      if api.nvim_win_is_valid(origin) then api.nvim_set_current_win(origin) end
      local name=picker.selected()
      if accept and name then M.accept(ws,name) end
    end})
end
return M
