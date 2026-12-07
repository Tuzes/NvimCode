local api=vim.api
local M={}
local ns=api.nvim_create_namespace('NvimCodeTree')
-- Stop at symlinks so a compact path cannot follow a directory cycle.
local function compact_node(node)
  local path,name=node.path,node.name
  while true do
    local handle=vim.uv.fs_opendir(path,nil,2)
    if not handle then break end
    local entries=vim.uv.fs_readdir(handle)
    vim.uv.fs_closedir(handle)
    if not entries or #entries~=1 or entries[1].type~='directory' then break end
    local child=entries[1].name
    path=vim.fs.joinpath(path,child)
    name=name..'/'..child
  end
  if path~=node.path then return {name=name,path=path,dir=true} end
end
function M.render(ws)
  if ws.left_mode ~= 'tree' then return end
  local buf=ws.panels.left
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  local lines, rows={},{}
  local selected
  local function visit(dir,depth)
    for _,node in ipairs(ws.children[dir] or {}) do
      node=node.compact or node
      table.insert(rows,node)
      local marker=node.dir and (ws.expanded[node.path] and '▾ ' or '▸ ') or '  '
      table.insert(lines,string.rep('  ',depth)..marker..vim.fn.strtrans(node.name))
      if node.path==ws.selected then selected=#rows end
      if node.dir and ws.expanded[node.path] then visit(node.path,depth+1) end
    end
  end
  visit(ws.root,0)
  ws.tree_rows=rows
  vim.bo[buf].modifiable=true
  api.nvim_buf_set_lines(buf,0,-1,false,lines)
  vim.bo[buf].modifiable=false
  api.nvim_buf_clear_namespace(buf,ns,0,-1)
  for row,node in ipairs(rows) do
    api.nvim_buf_set_extmark(buf,ns,row-1,0,{end_col=#lines[row],hl_group=node.dir and 'NvimCodeDirectory' or 'NvimCodeFile'})
  end
  if selected then
    api.nvim_buf_set_extmark(buf,ns,selected-1,0,{line_hl_group='Visual'})
    if ws.left and api.nvim_win_is_valid(ws.left) then api.nvim_win_set_cursor(ws.left,{selected,0}) end
  end
end
function M.expand(ws,path,done)
  ws.expanded[path]=true
  if ws.children[path] then M.render(ws); if done then done(true) end; return end
  vim.uv.fs_scandir(path,vim.schedule_wrap(function(err,handle)
    if ws.closed or not api.nvim_tabpage_is_valid(ws.tab) then return end
    if err then
      vim.notify(err,vim.log.levels.WARN)
      if done then done(false) end
      return
    end
    local nodes={}
    local ancestors={}
    local ancestor=path
    while ancestor do
      local real=vim.uv.fs_realpath(ancestor)
      if real then ancestors[real]=true end
      if ancestor==ws.root then break end
      local parent=vim.fs.dirname(ancestor)
      if parent==ancestor then break end
      ancestor=parent
    end
    while true do
      local name,kind=vim.uv.fs_scandir_next(handle)
      if not name then break end
      local child=vim.fs.joinpath(path,name)
      local dir=kind=='directory'
      local cycle=false
      if kind=='link' then
        local st=vim.uv.fs_stat(child)
        dir=st and st.type=='directory'
        cycle=dir and ancestors[vim.uv.fs_realpath(child)]
      end
      local node={name=name,path=child,dir=dir,cycle=cycle}
      if kind=='directory' then node.compact=compact_node(node) end
      table.insert(nodes,node)
    end
    table.sort(nodes,function(a,b)
      if a.dir~=b.dir then return a.dir end
      return a.name<b.name
    end)
    ws.children[path]=nodes
    M.render(ws)
    if done then done(true) end
  end))
end
function M.node_at(ws,row) return (ws.tree_rows or {})[row] end
function M.activate(ws,row)
  local node=M.node_at(ws,row)
  if not node then return end
  if node.cycle then vim.notify("Directory link cycle: "..node.path); return end
  if node.dir then
    if ws.expanded[node.path] then ws.expanded[node.path]=nil; M.render(ws)
    else M.expand(ws,node.path) end
  elseif require('nvimcode.documents').open_target(ws,node) then
    ws.activation=(ws.activation or 0)+1
    ws.selected=node.path
    M.render(ws)
  end
end
function M.reveal(ws,path)
  ws.activation=(ws.activation or 0)+1
  local id=ws.activation
  require('nvimcode.layout').show_left(ws,'tree')
  ws.selected=nil
  if not vim.uv.fs_stat(path) then M.render(ws); vim.notify('File no longer exists: '..path); return end
  local rel=vim.fs.relpath(ws.root,path)
  if not rel then M.render(ws); vim.notify('Outside workspace: '..path); return end
  local parts=vim.split(rel,'/',{plain=true})
  local function descend(dir,i)
    M.expand(ws,dir,function(ok)
      if not ok or ws.activation~=id then return end
      if i==#parts then ws.selected=path; M.render(ws)
      else descend(vim.fs.joinpath(dir,parts[i]),i+1) end
    end)
  end
  descend(ws.root,1)
end
return M
