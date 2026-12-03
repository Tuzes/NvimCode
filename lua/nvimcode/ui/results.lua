local api = vim.api
local M = {}
local ns = api.nvim_create_namespace('NvimCodeResults')

function M.render(ws)
  if ws.left_mode ~= 'search' then return end
  local buf, state = ws.panels.left, ws.search
  if not buf or not api.nvim_buf_is_valid(buf) then return end
  local paths = vim.tbl_keys(state.groups)
  table.sort(paths)
  local lines = {state.query, ('%d results in %d files'):format(state.total, #paths)}
  if state.status ~= '' then table.insert(lines, vim.fn.strtrans(state.status)) end
  local rows, spans = {}, {}
  local shown = 0
  for _, path in ipairs(paths) do
    if shown >= state.limit then break end
    local group = state.groups[path]
    local arrow = state.collapsed[path] and '▸ ' or '▾ '
    local parent = vim.fs.dirname(vim.fs.relpath(ws.root,path) or path)
    table.insert(lines, arrow..vim.fn.strtrans(vim.fs.basename(path))..' ('..#group..') '..vim.fn.strtrans(parent or '.'))
    rows[#lines] = {group=true,path=path}
    if not state.collapsed[path] then
      for _, hit in ipairs(group) do
        if shown >= state.limit then break end
        local prefix = ('    %d  '):format(hit.row)
        local before = vim.fn.strtrans(hit.line:sub(1,hit.col))
        local fragment = vim.fn.strcharpart(before,math.max(0,vim.fn.strchars(before)-10))
        local match = vim.fn.strtrans(hit.line:sub(hit.col+1,hit.stop))
        table.insert(lines,prefix..fragment..match..vim.fn.strcharpart(vim.fn.strtrans(hit.line:sub(hit.stop+1)),0,60))
        rows[#lines] = hit
        table.insert(spans,{#lines-1,#prefix+#fragment,#prefix+#fragment+#match})
        shown = shown+1
      end
    end
  end
  local visible=state.total
  for path in pairs(state.collapsed) do visible=visible-#(state.groups[path] or {}) end
  if shown < visible then table.insert(lines,'显示更多'); rows[#lines]={more=true} end
  ws.result_rows=rows
  vim.bo[buf].modifiable=true
  api.nvim_buf_set_lines(buf,0,-1,false,lines)
  vim.bo[buf].modifiable=false
  api.nvim_buf_clear_namespace(buf,ns,0,-1)
  for _,s in ipairs(spans) do
    api.nvim_buf_set_extmark(buf,ns,s[1],s[2],{end_col=s[3],hl_group='Search'})
  end
end

function M.path_at_group(ws,row)
  local item=(ws.result_rows or {})[row]
  return item and item.group and item.path or nil
end
function M.toggle_group(ws,path)
  ws.search.collapsed[path]=not ws.search.collapsed[path] or nil
  M.render(ws)
end
function M.activate_row(ws,row)
  local item=(ws.result_rows or {})[row]
  if not item then return end
  if item.more then ws.search.limit=ws.search.limit+200
  elseif item.group then return M.toggle_group(ws,item.path)
  else return require('nvimcode.search.workspace').jump(ws,item) end
  M.render(ws)
end
return M
