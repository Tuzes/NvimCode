return {run=function(c)
  local plugin=require('nvimcode')
  local opts=plugin.setup({tools={rg='/path with spaces/rg'}})
  local ok,err=pcall(plugin.setup,{tools={rg={}}})
  vim.cmd('runtime plugin/nvimcode.lua')
  c.save('environment.json',{neovim=vim.version().major..'.'..vim.version().minor..'.'..vim.version().patch,rg=vim.fn.system({'rg','--version'}),profile=c.profile})
  c.save('bootstrap.json',{c.check('valid options preserved',opts,plugin.options),c.check('rejected invalid option',false,ok),c.check('field error',true,tostring(err):find('tools.rg',1,true)~=nil),c.check('command registered',2,vim.fn.exists(':NvimCode'))})
end}
