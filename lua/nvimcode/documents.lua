local api = vim.api
local view = require('nvimcode.view')
local M = {}
local ns=api.nvim_create_namespace("NvimCodeOpenFiles")
function M.list_open(ws)
  local docs = {}
  for buf in pairs(ws.docs) do
    if api.nvim_buf_is_valid(buf) and vim.bo[buf].buflisted then
      local path = api.nvim_buf_get_name(buf)
      if path ~= '' and vim.bo[buf].buftype == '' then
        table.insert(docs, {buf=buf, path=path, name=vim.fs.basename(path)})
      end
    end
  end
  table.sort(docs, function(a,b)
    local x,y = vim.fn.tolower(a.name),vim.fn.tolower(b.name)
    if x == y then return a.path < b.path end
    return x < y
  end)
  return docs
end
function M.render_open(ws)
  local buf = ws.panels.right
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  ws.open_rows = M.list_open(ws)
  local lines = {}
  local spans={}
  local counts={}
  for _,doc in ipairs(ws.open_rows) do counts[doc.name]=(counts[doc.name] or 0)+1 end
  for _, doc in ipairs(ws.open_rows) do
    local active = api.nvim_win_get_buf(ws.center) == doc.buf
    local parent = vim.fs.dirname(doc.path)
    if vim.startswith(parent,ws.root..'/') then parent=parent:sub(#ws.root+2) end
    local label=doc.name
    if counts[doc.name]>1 then
      local parts=vim.split(doc.path,'/',{plain=true})
      for n=#parts-1,1,-1 do
        label=parts[n]..'/'..label
        local unique=true
        for _,other in ipairs(ws.open_rows) do
          if other.buf~=doc.buf and vim.endswith(other.path,'/'..label) then unique=false; break end
        end
        if unique then break end
      end
    end
    local prefix=active and '› ' or '  '
    local stop=#prefix+#vim.fn.strtrans(label)+(vim.bo[doc.buf].modified and 2 or 0)
    table.insert(spans,{start=#prefix,stop=stop,dirty=vim.bo[doc.buf].modified})
    table.insert(lines,(active and '› ' or '  ')..vim.fn.strtrans(label)..(vim.bo[doc.buf].modified and ' * ' or '  ')..vim.fn.strtrans(parent))
  end
  vim.bo[buf].modifiable=true
  api.nvim_buf_set_lines(buf,0,-1,false,lines)
  vim.bo[buf].modifiable=false
  api.nvim_buf_clear_namespace(buf,ns,0,-1)
  for i,span in ipairs(spans) do
    api.nvim_buf_set_extmark(buf,ns,i-1,span.start,{end_col=span.stop,hl_group=span.dirty and 'NvimCodeModified' or 'Normal'})
    api.nvim_buf_set_extmark(buf,ns,i-1,span.stop,{end_col=#lines[i],hl_group='NvimCodePath'})
  end
end
function M.open_target(ws,target)
  local buf = target.buf
  if not buf then
    if vim.fn.filereadable(target.path) ~= 1 then
      vim.notify('Cannot open '..target.path,vim.log.levels.WARN)
      return false
    end
    buf = vim.fn.bufadd(target.path)
  end
  if not api.nvim_buf_is_valid(buf) then return false end
  view.save(ws,api.nvim_win_get_buf(ws.center))
  api.nvim_set_current_win(ws.center)
  vim.cmd('hide buffer '..buf)
  vim.bo[buf].buflisted=true
  ws.docs[buf]=true
  view.restore(ws,buf)
  if target.row then api.nvim_win_set_cursor(ws.center,{target.row,target.col or 0}) end
  M.render_open(ws)
  return true
end
function M.close(ws,buf)
  if not ws.docs[buf] then return end
  if api.nvim_win_get_buf(ws.center)==buf then
    local nextbuf
    for _,doc in ipairs(M.list_open(ws)) do if doc.buf~=buf then nextbuf=doc.buf; break end end
    if nextbuf then M.open_target(ws,{buf=nextbuf})
    else api.nvim_win_call(ws.center,function() vim.cmd('hide enew') end) end
  end
  ws.docs[buf]=nil
  ws.closed_docs[buf]=true
  M.render_open(ws)
end
function M.activate_from_list(ws,buf)
  if M.open_target(ws,{buf=buf}) then
    require('nvimcode.tree').reveal(ws,api.nvim_buf_get_name(buf))
  end
end
return M
