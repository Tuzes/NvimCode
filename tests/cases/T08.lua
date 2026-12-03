return {run=function(c)
  local ws=c.open()
  local grep=require('nvimcode.search.workspace')
  local function search(w,query)
    w.left_mode='search'
    grep.search(w,query)
    c.wait(function() return w.search.done end)
  end
  grep.search(ws,'old query')
  search(ws,'ModelResponse')
  local groups=ws.search.groups
  c.save('groups.json',{c.check('files',3,vim.tbl_count(groups)),c.check('hits',5,ws.search.total)})
  local hits=groups[c.root..'/src/a/ModelResponse.java']
  local jumps={}
  for i=2,3 do
    assert(grep.jump(ws,hits[i]))
    table.insert(jumps,c.check('UTF-8 column',{3,i==2 and 23 or 37},vim.api.nvim_win_get_cursor(ws.center)))
  end
  vim.api.nvim_buf_set_lines(0,2,3,false,{'modified'})
  table.insert(jumps,c.check('stale hit rejected',false,grep.jump(ws,hits[2])))
  local config=require('nvimcode')
  local opts=vim.deepcopy(config.options)
  local mock=c.base..'/rg partial'
  local row=vim.json.encode({type='match',data={path={text='./docs/notes.txt'},lines={text='MODELRESPONSE'},line_number=1,submatches={{start=0,['end']=13}}}})
  vim.fn.writefile({'#!/bin/sh',"echo '"..row.."'","echo 'read failed' >&2",'exit 2'},mock)
  assert(vim.uv.fs_chmod(mock,493))
  config.setup(vim.tbl_deep_extend('force',opts,{tools={rg=mock}}))
  search(ws,'ModelResponse')
  table.insert(jumps,c.check('partial count retained',1,ws.search.total))
  table.insert(jumps,c.check('partial warning',true,ws.search.status:find('read failed',1,true)~=nil))
  config.setup(opts)
  c.save('jumps.json',jumps)
  local big=require('nvimcode.workspace').open(c.base..'/scale')
  search(big,'ModelResponse')
  local results=require('nvimcode.ui.results')
  local loads=0
  while big.result_rows[#vim.api.nvim_buf_get_lines(big.panels.left,0,-1,false)].more do
    loads=loads+1
    assert(loads<12,'pagination failed to finish')
    results.activate_row(big,#vim.api.nvim_buf_get_lines(big.panels.left,0,-1,false))
  end
  c.check('all rows available',1947+161+2,vim.api.nvim_buf_line_count(big.panels.left))
  c.save('scale.json',{c.check('all files',161,vim.tbl_count(big.search.groups)),c.check('all hits',1947,big.search.total)})
end}
