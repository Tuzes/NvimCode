return {run=function(c)
  local leaf=c.root..'/com/tuzes/config'
  vim.fn.mkdir(leaf,'p')
  vim.fn.writefile({},leaf..'/first')
  vim.fn.writefile({},leaf..'/second')
  local w=c.open()
  c.wait(function() return w.children[w.root]~=nil end)
  local tree=require('nvimcode.tree')
  local function row_for(path)
    for i,node in ipairs(w.tree_rows) do
      if node.path==path then return i end
    end
  end
  local compact_row=assert(row_for(leaf))
  assert(tree.node_at(w,compact_row).name=='com/tuzes/config')
  tree.activate(w,compact_row)
  c.wait(function() return row_for(leaf..'/first') end)
  for _,name in ipairs({'first','second'}) do
    local path=leaf..'/'..name
    tree.activate(w,row_for(path))
    assert(w.selected==path and vim.api.nvim_buf_get_name(0)==path)
  end
  local docs=require('nvimcode.documents')
  for _,doc in ipairs(docs.list_open(w)) do docs.close(w,doc.buf) end
  assert(vim.uv.fs_symlink(w.root,w.root..'/src/loop'))
  tree.expand(w,w.root..'/src')
  c.wait(function() return w.children[w.root..'/src']~=nil end)
  c.save('tree.json',{c.check('src contains loop and two directories',3,#w.children[w.root..'/src']),c.check('ancestor link marked as cycle',true,w.children[w.root..'/src'][3].cycle)})
  for _,p in ipairs({'lang/zeta.py','src/b/ModelResponse.java','lang/alpha.kt','src/a/ModelResponse.java'}) do c.target(w,p) end
  local names=vim.tbl_map(function(d) return vim.fs.relpath(w.root,d.path) end,docs.list_open(w))
  c.save('open-files.json',{c.check('stable name and path order',{'lang/alpha.kt','src/a/ModelResponse.java','src/b/ModelResponse.java','lang/zeta.py'},names),c.check('deleted target rejected',false,docs.open_target(w,{path=c.root..'/removed'}))})
end}
