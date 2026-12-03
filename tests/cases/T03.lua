return {run=function(c)
  local w=c.open()
  c.wait(function() return w.children[w.root]~=nil end)
  local tree=require('nvimcode.tree')
  assert(vim.uv.fs_symlink(w.root,w.root..'/src/loop'))
  tree.expand(w,w.root..'/src')
  c.wait(function() return w.children[w.root..'/src']~=nil end)
  c.save('tree.json',{c.check('src contains loop and two directories',3,#w.children[w.root..'/src']),c.check('ancestor link marked as cycle',true,w.children[w.root..'/src'][3].cycle)})
  for _,p in ipairs({'lang/zeta.py','src/b/ModelResponse.java','lang/alpha.kt','src/a/ModelResponse.java'}) do c.target(w,p) end
  local docs=require('nvimcode.documents')
  local names=vim.tbl_map(function(d) return vim.fs.relpath(w.root,d.path) end,docs.list_open(w))
  c.save('open-files.json',{c.check('stable name and path order',{'lang/alpha.kt','src/a/ModelResponse.java','src/b/ModelResponse.java','lang/zeta.py'},names),c.check('deleted target rejected',false,docs.open_target(w,{path=c.root..'/removed'}))})
end}
