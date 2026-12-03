return {run=function(c)
  local w=c.open()
  local clip=require('nvimcode.clipboard')
  local path=w.root..'/docs/含 空格.txt'
  if c.profile=='fallback' then
    c.save('provider-error.json',c.check('unavailable clipboard',false,clip.copy_path(path)))
  else
    assert(clip.copy_path(path))
    local r
    c.wait(function()
      r=vim.system({'xclip','-selection','clipboard','-o'}):wait(1000)
      return r.code==0 and r.stdout==path
    end)
    c.check('clipboard readback',path,r.stdout)
    vim.fn.writefile({r.stdout},c.dir..'/clipboard-readback.txt','b')
    local old=vim.fn.setreg
    vim.fn.setreg=function() error('simulated write error') end
    local ok,copied=pcall(clip.copy_path,path)
    vim.fn.setreg=old
    c.save('provider-error.json',c.check('write failure reported',true,ok and copied==false))
  end
end}
