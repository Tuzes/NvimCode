local api=vim.api
local M={}
local ns=api.nvim_create_namespace('NvimCodeMouse')
local pending,pressed
local function target(ws,pos)
  if pos.line<1 or vim.fn.screenpos(pos.winid,pos.line,1).row~=pos.screenrow then return end
  if pos.winid==ws.right then
    local doc=(ws.open_rows or {})[pos.line]
    if doc then return 'document',doc.buf end
  elseif pos.winid==ws.left then
    if ws.left_mode=='tree' then
      local node=require('nvimcode.tree').node_at(ws,pos.line)
      if node then return 'tree',node.path end
    else
      local item=(ws.result_rows or {})[pos.line]
      if item then return 'result',item end
    end
  end
end
local function perform(click,double)
  local ws=click.ws
  if ws.closed or api.nvim_get_current_tabpage()~=ws.tab then return end
  if click.kind=='document' then
    local docs=require('nvimcode.documents')
    if double then docs.close(ws,click.id) else docs.activate_from_list(ws,click.id) end
  elseif click.kind=='tree' then
    if double then require('nvimcode.clipboard').copy_path(click.id)
    elseif ws.left_mode=='tree' then
      for row,node in ipairs(ws.tree_rows) do
        if node.path==click.id then require('nvimcode.tree').activate(ws,row); break end
      end
    end
  elseif ws.left_mode=='search' then
    if double and click.id.path then require('nvimcode.clipboard').copy_path(click.id.path)
    else
      for row,item in pairs(ws.result_rows or {}) do
        if item==click.id then require('nvimcode.ui.results').activate_row(ws,row); break end
      end
    end
  end
end
local function release(click)
  local prior=pending
  pending=nil
  if prior then
    if prior.ws==click.ws and prior.kind==click.kind and prior.id==click.id and click.time-prior.time<=200 then
      vim.schedule(function() perform(click,true) end)
      return
    end
    vim.schedule(function() perform(prior,false) end)
  end
  pending=click
  vim.defer_fn(function()
    if pending==click then pending=nil; perform(click,false) end
  end,200)
end
function M.listen(tabs)
  local events={}
  for _,prefix in ipairs({'','2-','3-','4-'}) do
    for _,event in ipairs({'LeftMouse','LeftRelease','LeftDrag'}) do events[vim.keycode('<'..prefix..event..'>')]=event end
  end
  local wheel={
    [vim.keycode('<ScrollWheelDown>')]=vim.keycode('<C-e>'),
    [vim.keycode('<ScrollWheelUp>')]=vim.keycode('<C-y>'),
  }
  vim.on_key(function(key)
    local event=events[key]
    if not event and not wheel[key] then return end
    local ws=tabs[api.nvim_get_current_tabpage()]
    local pos=vim.fn.getmousepos()
    if wheel[key] then
      local win=pos.winid
      if not ws or (win~=ws.left and win~=ws.center and win~=ws.right) then return end
      local count=tonumber(vim.o.mousescroll:match('ver:(%d+)')) or 3
      if count>0 then
        vim.schedule(function()
          if ws.closed or not api.nvim_win_is_valid(win) then return end
          api.nvim_win_call(win,function() vim.cmd.normal({args={count..wheel[key]},bang=true}) end)
        end)
      end
      return ''
    end
    if event=='LeftMouse' then
      pressed=nil
      if not ws or (pos.winid~=ws.left and pos.winid~=ws.right) then return end
      if ws.scrollbar and pos.wincol==api.nvim_win_get_width(pos.winid) then return end
      local kind,id=target(ws,pos)
      if not kind then return end
      pressed={ws=ws,kind=kind,id=id,time=vim.uv.hrtime()/1e6}
    elseif pressed then
      if event=='LeftDrag' then pressed.dragged=true
      else
        local click=pressed
        pressed=nil
        if ws==click.ws and not click.dragged then
          local kind,id=target(ws,pos)
          if kind==click.kind and id==click.id then release(click) end
        end
      end
    else return end
    return ''
  end,ns)
end
function M.stop() pressed=nil; pending=nil; vim.on_key(nil,ns) end
local mappings={}
function M.attach_keys(buf)
  if mappings[buf] then return end
  mappings[buf]={}
  local cmds={save="NvimCodeSave",find='NvimCodeFind',grep='NvimCodeGrep',files='NvimCodeFindFile',grep_fallback='NvimCodeGrep'}
  api.nvim_buf_call(buf,function()
    for name,lhs in pairs(require('nvimcode').options.keys) do
      for _,mode in ipairs({'n','i'}) do
        local previous=vim.fn.maparg(lhs,mode,false,true)
        table.insert(mappings[buf],{mode=mode,lhs=lhs,previous=previous})
        vim.keymap.set(mode,lhs,'<Cmd>'..cmds[name]..'<CR>',{buffer=buf,silent=true})
      end
    end
  end)
end
function M.detach_keys(buf)
  local maps=mappings[buf]
  mappings[buf]=nil
  if not maps or not api.nvim_buf_is_valid(buf) then return end
  api.nvim_buf_call(buf,function()
    for _,m in ipairs(maps) do
      pcall(vim.keymap.del,m.mode,m.lhs,{buffer=buf})
      if m.previous.buffer==1 then vim.fn.mapset(m.mode,false,m.previous) end
    end
  end)
end
return M
