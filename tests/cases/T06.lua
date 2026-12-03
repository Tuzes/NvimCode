return {run=function(c)
  local w=c.open()
  c.target(w,'src/a/ModelResponse.java')
  local api=vim.api
  local initial=api.nvim_win_get_cursor(w.center)
  vim.cmd.NvimCodeFind()
  api.nvim_buf_set_lines(0,0,-1,false,{'ModelResponse'})
  vim.cmd('doautocmd <nomodeline> TextChangedI')
  local positions={api.nvim_win_get_cursor(w.center)}
  local function key(lhs)
    vim.fn.maparg(lhs,'i',false,true).callback()
  end
  for _,k in ipairs({'<Down>','<Down>','<Down>','<Up>'}) do key(k); table.insert(positions,api.nvim_win_get_cursor(w.center)) end
  c.save('navigation.json',c.check('case-insensitive wrap',{{2,13},{3,23},{3,37},{2,13},{3,37}},positions))
  key('<Esc>')
  local checks={c.check('cancel restores cursor',initial,api.nvim_win_get_cursor(w.center))}
  api.nvim_buf_set_lines(0,-1,-1,false,{'literal [.*] and modelresponse'})
  vim.cmd.NvimCodeFind()
  local function query(q)
    api.nvim_buf_set_lines(0,0,-1,false,{q})
    vim.cmd('doautocmd <nomodeline> TextChangedI')
    local t=api.nvim_win_get_config(0).title
    return t[1][1]
  end
  table.insert(checks,c.check('unsaved occurrences',true,query('MODELRESPONSE'):find('/4',1,true)~=nil))
  table.insert(checks,c.check('literal punctuation',true,query('[.*]'):find('/1',1,true)~=nil))
  table.insert(checks,c.check('absent literal',true,query('absent'):find('No results',1,true)~=nil))
  key('<Esc>')
  c.save('cancel.json',checks)
end}
