local api=vim.api
local process=require('nvimcode.search.process')
local results=require('nvimcode.ui.results')
local M={}
local function bytes(field)
  return field.text or vim.base64.decode(field.bytes)
end
function M.on_match(ws,state,event)
  if event.type=='match' then
    local data=event.data
    local path=vim.fs.joinpath(ws.root,(bytes(data.path):gsub('^%./','')))
    local group=state.groups[path] or {}
    state.groups[path]=group
    local line=bytes(data.lines):gsub('\r?\n$','')
    for _,m in ipairs(data.submatches) do
      table.insert(group,{path=path,row=data.line_number,col=m.start,stop=m['end'],line=line})
      state.total=state.total+1
    end
  end
end
function M.jump(ws,hit)
  if vim.fn.filereadable(hit.path)~=1 then vim.notify('File removed: '..hit.path); return false end
  local buf=vim.fn.bufadd(hit.path)
  vim.fn.bufload(buf)
  local line=api.nvim_buf_get_lines(buf,hit.row-1,hit.row,false)[1]
  if line~=hit.line then vim.notify('Search result changed. Refresh the query.'); return false end
  return require('nvimcode.documents').open_target(ws,{buf=buf,row=hit.row,col=hit.col})
end
function M.search(ws,query)
  process.cancel(ws,'grep')
  local state={query=query,total=0,groups={},collapsed={},limit=200,status=''}
  ws.search=state
  results.render(ws)
  if query=='' then return end
  local rg=require('nvimcode.tools').resolve('rg')
  if not rg then state.status='Configure tools.rg'; results.render(ws); return end
  state.status='Searching…'
  vim.defer_fn(function()
    if ws.closed or ws.search~=state then return end
    process.start(ws,'grep',{rg,'--no-config','--json','--ignore-case','--fixed-strings','--',query,'.'},'\n',{
      records=function(records)
        for _,record in ipairs(records) do
          local event=vim.json.decode(record)
          M.on_match(ws,state,event)
        end
        if not state.redraw then
          state.redraw=true
          vim.defer_fn(function() state.redraw=false; if ws.search==state then results.render(ws) end end,40)
        end
      end,
      done=function(code,err)
        state.done=true
        state.status=code>1 and ('Partial results: '..err) or (state.total==0 and 'No results' or '')
        results.render(ws)
      end})
  end,80)
end
function M.start(ws)
  local layout=require('nvimcode.layout')
  layout.show(ws,'left')
  ws.left_mode='search'
  vim.wo[ws.left].winbar=' Search'
  require('nvimcode.ui.query').open({anchor=ws.left,title='Workspace search',initial=ws.search and ws.search.query,
    change=function(q) M.search(ws,q) end,finish=function(accept)
      if ws.closed then return end
      if accept then api.nvim_set_current_win(ws.left)
      else layout.show_left(ws,'tree'); api.nvim_set_current_win(ws.center) end
    end})
end
return M
