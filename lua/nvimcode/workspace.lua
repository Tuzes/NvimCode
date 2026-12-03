local api = vim.api
local layout = require('nvimcode.layout')
local M = { tabs = {} }
local function touch(ws)
  local sec,usec=vim.uv.gettimeofday()
  ws.last_opened=sec+usec/1e6
end
local function release(ws)
  ws.closed=true
  for channel in pairs(ws.jobs or {}) do require('nvimcode.search.process').cancel(ws,channel) end
  for buf in pairs(ws.key_buffers) do
    local shared=false
    for _,other in pairs(M.tabs) do if other~=ws and other.key_buffers[buf] then shared=true end end
    if not shared then require('nvimcode.input').detach_keys(buf) end
  end
  M.tabs[ws.tab] = nil
  for buf in pairs(ws.docs) do
    local retained=false
    for _, other in pairs(M.tabs) do if other.docs[buf] then retained=true end end
    if not retained then require('nvimcode.editing').detach(buf) end
  end
  if not next(M.tabs) then require('nvimcode.input').stop(); require('nvimcode.scrollbar').detach() end
  for _, buf in pairs(ws.panels) do
    if api.nvim_buf_is_valid(buf) then api.nvim_buf_delete(buf, {force = true}) end
  end
end
function M.open(path)
  local root = vim.uv.fs_realpath(path)
  assert(root and vim.fn.isdirectory(root) == 1, 'Invalid workspace directory: ' .. path)
  for tab, ws in pairs(M.tabs) do
    if ws.root == root and api.nvim_tabpage_is_valid(tab) then
      api.nvim_set_current_tabpage(tab)
      layout.resize(ws)
      return ws
    end
  end
  vim.cmd.tabnew()
  vim.o.hidden=true
  local ws = {root = root, tab = api.nvim_get_current_tabpage(), center = api.nvim_get_current_win(), key_buffers = {}, panels = {}, docs = {}, closed_docs = {}, views = {}, children = {}, expanded = {}, left_mode = "tree"}
  touch(ws)
  M.tabs[ws.tab] = ws
  require("nvimcode.input").listen(M.tabs)
  for _, buf in ipairs(api.nvim_list_bufs()) do
    if api.nvim_buf_is_loaded(buf) and vim.bo[buf].buflisted and vim.fs.relpath(root,api.nvim_buf_get_name(buf)) then ws.docs[buf]=true end
  end
  local buf=api.nvim_win_get_buf(ws.center)
  ws.key_buffers[buf]=true
  require('nvimcode.input').attach_keys(buf)
  layout.mount(ws)
  require('nvimcode.scrollbar').attach(ws)
  require('nvimcode.tree').expand(ws,root)
  require('nvimcode.documents').render_open(ws)
  local ok,err=pcall(require('nvimcode.history').restore,ws)
  ws.restoring=false
  if not ok then vim.notify('Workspace restore: '..tostring(err),vim.log.levels.ERROR) end
  require('nvimcode.documents').render_open(ws)
  if ok then require('nvimcode.history').save(ws) end
  return ws
end
function M.close()
  local ws = M.tabs[api.nvim_get_current_tabpage()]
  if not ws then return end
  require('nvimcode.history').save(ws)
  if #api.nvim_list_tabpages() > 1 then
    vim.cmd('hide tabclose')
  else
    for _, side in ipairs({'left','right'}) do
      if ws[side] and api.nvim_win_is_valid(ws[side]) then api.nvim_win_close(ws[side], true) end
    end
  end
  release(ws)
end
local group = api.nvim_create_augroup('NvimCodeWorkspace', {clear=true})
api.nvim_create_autocmd('TabLeave',{group=group,callback=function()
  local ws=M.tabs[api.nvim_get_current_tabpage()]
  if not ws then return end
  if not M.exiting then require('nvimcode.history').save(ws) end
  for buf in pairs(ws.key_buffers) do
    require('nvimcode.input').detach_keys(buf)
    require('nvimcode.editing').detach(buf)
  end
end})
api.nvim_create_autocmd('VimLeavePre',{group=group,callback=function()
  if not M.exiting then for _,ws in pairs(M.tabs) do require('nvimcode.history').save(ws) end end
end})
api.nvim_create_autocmd('TabEnter',{group=group,callback=function()
  local ws=M.tabs[api.nvim_get_current_tabpage()]
  if not ws or not api.nvim_win_is_valid(ws.center) then return end
  touch(ws)
  local buf=api.nvim_win_get_buf(ws.center)
  require('nvimcode.input').attach_keys(buf)
  ws.key_buffers[buf]=true
  if api.nvim_buf_get_name(buf)~='' then require('nvimcode.editing').attach(buf) end
end})
api.nvim_create_autocmd('VimResized', {group=group, callback=function()
  for _, ws in pairs(M.tabs) do layout.resize(ws) end
end})
api.nvim_create_autocmd({'BufEnter','BufFilePost','BufModifiedSet','BufDelete','BufWipeout','BufWinLeave'}, {
  group=group, callback=function(ev)
    for _, ws in pairs(M.tabs) do
      if api.nvim_win_is_valid(ws.center) then
        if ev.event=='BufWinLeave' then require('nvimcode.view').save(ws,ev.buf)
        elseif ev.event=='BufDelete' or ev.event=='BufWipeout' then ws.docs[ev.buf]=nil
        elseif ws.tab==api.nvim_get_current_tabpage() and api.nvim_win_get_buf(ws.center)==ev.buf and vim.bo[ev.buf].buftype=='' and api.nvim_buf_get_name(ev.buf)~='' then
          ws.closed_docs[ev.buf]=nil
          ws.docs[ev.buf]=true
          ws.key_buffers[ev.buf]=true
          require('nvimcode.input').attach_keys(ev.buf)
          require('nvimcode.editing').attach(ev.buf)
        end
        if not ws.refresh_pending then
          ws.refresh_pending=true
          vim.schedule(function()
            ws.refresh_pending=false
            if M.tabs[ws.tab]==ws and api.nvim_win_is_valid(ws.center) then require('nvimcode.documents').render_open(ws) end
          end)
        end
      end
    end
  end,
})
api.nvim_create_autocmd('TabClosed', {group=group, callback=function()
  vim.schedule(function()
    for tab, ws in pairs(M.tabs) do
      if not api.nvim_tabpage_is_valid(tab) then release(ws) end
    end
  end)
end})
return M
