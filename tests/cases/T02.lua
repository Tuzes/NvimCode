return {run=function(c)
  local w=c.open()
  local workspace=require('nvimcode.workspace')
  local api=vim.api
  local result={c.check('three columns',{'row',{{'leaf',w.left},{'leaf',w.center},{'leaf',w.right}}},vim.fn.winlayout())}
  table.insert(result,c.check('reuse tab',w.tab,c.open().tab))
  local second=workspace.open(c.base..'/scale')
  assert(second.tab~=w.tab and second.root~=w.root)
  c.open()
  api.nvim_win_close(w.left,true)
  vim.cmd.NvimCodeTree()
  assert(api.nvim_win_is_valid(w.left))
  api.nvim_set_current_win(w.center)
  vim.o.columns=70
  require('nvimcode.layout').resize(w)
  table.insert(result,c.check('narrow layout',1,#api.nvim_tabpage_list_wins(w.tab)))
  vim.o.columns=120
  require('nvimcode.layout').resize(w)
  table.insert(result,c.check('restore layout',3,#api.nvim_tabpage_list_wins(w.tab)))
  c.save('layout.json',result)
  c.target(w,'docs/notes.txt')
  local buf=api.nvim_get_current_buf()
  api.nvim_buf_set_lines(buf,0,1,false,{'unsaved'})
  local ok=pcall(workspace.open,c.root..'/missing')
  workspace.close()
  c.save('lifecycle.json',{c.check('missing root rejected',false,ok),c.check('modified document retained','unsaved',api.nvim_buf_get_lines(buf,0,1,false)[1])})
end}
