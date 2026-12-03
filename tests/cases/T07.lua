return {run=function(c)
  local ws=c.open()
  local process=require('nvimcode.search.process')
  local function run(argv,delimiter)
    local output,exit={},nil
    process.start(ws,'test',argv,delimiter,{records=function(rows) vim.list_extend(output,rows) end,done=function(code) exit=code end})
    c.wait(function() return exit~=nil end)
    return {exit=exit,output=output}
  end
  local nul=string.char(0)
  local chunked=run({'python3','-c',[[import os,time
b='中文'.encode();os.write(1,b[:2]);time.sleep(.04);os.write(1,b[2:]+bytes([0])+b'a b'+bytes([0]))]]},nul)
  c.save('process.json',c.check('byte stream',{output={'中文','a b'},exit=0},chunked))
  local missing=run({ws.root..'/no-such-program'},'\n')
  local absent=run({'rg','--no-config','--fixed-strings','--','absentXYZ','.'},'\n')
  local partial=run({'python3','-c',"import sys;print('partial');sys.exit(2)"},'\n')
  local stale=false
  process.start(ws,'test',{'python3','-c',"import time;time.sleep(.1);print('old')"},'\n',{
    records=function() stale=true end,done=function() stale=true end})
  local newest=run({'python3','-c',"print('new')"},'\n')
  vim.wait(150)
  c.check('cancelled generation ignored',false,stale)
  c.check('replacement request',{'new'},newest.output)
  c.check('partial results with nonzero exit',{exit=2,output={'partial'}},partial)
  c.save('tool-errors.log',{c.check('spawn failure',2,missing.exit),c.check('no matches',1,absent.exit)})
end}
