local api, uv = vim.api, vim.uv
local M = {}
local function directory()
  return vim.env.NVIMCODE_HISTORY_DIR or vim.fs.joinpath(vim.fn.expand('~'), '.nvimcode')
end
local function filename(root)
  return vim.fs.joinpath(directory(),vim.fn.sha256(root)..'.json')
end
local function prune()
  local entries={}
  for name,kind in vim.fs.dir(directory()) do
    if kind=='file' and #name==69 and name:match('^%x+%.json$') then
      local path=vim.fs.joinpath(directory(),name)
      local stat=uv.fs_stat(path)
      if stat then table.insert(entries,{path=path,time=stat.mtime}) end
    end
  end
  table.sort(entries,function(a,b)
    if a.time.sec==b.time.sec then return a.time.nsec>b.time.nsec end
    return a.time.sec>b.time.sec
  end)
  for i=31,#entries do uv.fs_unlink(entries[i].path) end
end
function M.save(ws,discard)
  if ws.restoring then return end
  local docs={}
  local current=api.nvim_win_is_valid(ws.center) and api.nvim_win_get_buf(ws.center)
  if current then require('nvimcode.view').save(ws,current) end
  local function capture(buf,closed)
    if not api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype~='' then return end
    local path=api.nvim_buf_get_name(buf)
    local dirty=vim.bo[buf].modified and not discard
    if (closed or path=='') and not dirty then return end
    local doc={path=path,closed=closed,active=buf==current,view=ws.views[buf]}
    if dirty then
      doc.lines=api.nvim_buf_get_lines(buf,0,-1,false)
      doc.eol=vim.bo[buf].endofline
    end
    table.insert(docs,doc)
  end
  for buf in pairs(ws.docs) do capture(buf,false) end
  for buf in pairs(ws.closed_docs or {}) do capture(buf,true) end
  if current and not ws.docs[current] and not (ws.closed_docs or {})[current] then capture(current,false) end
  local root=directory()
  vim.fn.mkdir(root,'p',448)
  local dest=filename(ws.root)
  local tmp=dest..'.'..uv.os_getpid()..'.tmp'
  local payload=vim.json.encode({root=ws.root,docs=docs,expanded=ws.expanded,selected=ws.selected})
  assert(vim.fn.writefile({payload},tmp,'bs')==0,'Cannot write workspace history')
  assert(uv.fs_chmod(tmp,384))
  if ws.last_opened then assert(uv.fs_utime(tmp,ws.last_opened,ws.last_opened)) end
  assert(uv.fs_rename(tmp,dest))
  prune()
end
function M.restore(ws)
  local path=filename(ws.root)
  if vim.fn.filereadable(path)==0 then return end
  local data=vim.json.decode(table.concat(vim.fn.readfile(path),'\n'))
  if data.root~=ws.root then return end
  ws.docs={}
  ws.restoring=true
  local active
  for _,doc in ipairs(data.docs) do
    if doc.lines or vim.fn.filereadable(doc.path)==1 then
      local buf
      if doc.path=='' then buf=api.nvim_create_buf(true,false) else buf=vim.fn.bufadd(doc.path) end
      local already_dirty=vim.bo[buf].modified
      vim.fn.bufload(buf)
      if doc.lines and not already_dirty then
        api.nvim_buf_set_lines(buf,0,-1,false,doc.lines)
        vim.bo[buf].endofline=doc.eol
        vim.bo[buf].modified=true
      end
      vim.bo[buf].buflisted=true
      if doc.closed then ws.closed_docs[buf]=true; ws.docs[buf]=nil else ws.docs[buf]=true end
      ws.views[buf]=doc.view
      if doc.active and not doc.closed then active=buf end
    end
  end
  if active then require('nvimcode.documents').open_target(ws,{buf=active}) end
  local tree=require('nvimcode.tree')
  for dir,expanded in pairs(data.expanded or {}) do
    if expanded and vim.uv.fs_stat(dir) then tree.expand(ws,dir) end
  end
  if data.selected then tree.reveal(ws,data.selected) end
  ws.restoring=false
end
return M
