return {run=function(c)
  local w=c.open()
  local function find(q)
    local items
    require('nvimcode.search.files').find(w,q,function(new) items=new end)
    c.wait(function() return items~=nil end)
    return items
  end
  local items=find('modelresponse')
  c.save('candidates.json',{c.check('basename match',{'src/a/ModelResponse.java','src/b/ModelResponse.java'},items),c.check('literal option-like pattern',{},find('-xyz'))})
  local unusual='-中 [x]\nfile.txt'
  vim.fn.writefile({'sample'},w.root..'/'..unusual)
  c.check('literal and NUL framed filename',{unusual},find('-中 [x]'))
  c.target(w,unusual)
  require('nvimcode.documents').render_open(w)
  c.target(w,items[2])
  local original=require('nvimcode').options
  require('nvimcode').setup({tools={rg='/missing/rg',fd='/missing/fd'}})
  local warning
  require('nvimcode.search.files').find(w,'x',function(_,msg) warning=msg end)
  c.check('missing programs guidance',true,warning:find('tools.rg',1,true)~=nil)
  require('nvimcode').setup(original)
  c.save('opened.json',c.check('second file',w.root..'/'..items[2],vim.api.nvim_buf_get_name(0)))
end}
