return {run=function(c)
  local w=c.open()
  c.target(w,'docs/long.txt')
  local keys={}
  for key,cmd in pairs({['<C-f>']='NvimCodeFind',['<C-S-f>']='NvimCodeGrep',['<C-p>']='NvimCodeFindFile',['<leader>F']='NvimCodeGrep'}) do
    for _,mode in ipairs({'n','i'}) do
      table.insert(keys,c.check(key..' '..mode,'<Cmd>'..cmd..'<CR>',vim.fn.maparg(key,mode)))
    end
  end
  c.save('keys.json',keys)
  c.save('scrollview.json',c.check('scrollview profile',c.profile=='full',w.scrollbar))
end}
