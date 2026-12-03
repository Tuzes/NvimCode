local M={}
function M.cancel(ws,channel)
  local job=ws.jobs and ws.jobs[channel]
  if job then
    ws.jobs[channel]=nil
    if job.handle then pcall(job.handle.kill,job.handle,15) end
  end
end
function M.start(ws,channel,argv,delimiter,handlers)
  M.cancel(ws,channel)
  ws.jobs=ws.jobs or {}
  local job={tail=''}
  ws.jobs[channel]=job
  local function deliver(records)
    vim.schedule(function()
      if ws.jobs[channel]==job then handlers.records(records) end
    end)
  end
  local ok,handle=pcall(vim.system,argv,{cwd=ws.root,text=false,stdout=function(err,data)
    if err then job.error=err end
    if not data then return end
    local parts=vim.split(job.tail..data,delimiter,{plain=true})
    job.tail=table.remove(parts)
    if #parts>0 then deliver(parts) end
  end},function(result)
    if job.tail~='' then deliver({job.tail}) end
    vim.schedule(function()
      if ws.jobs[channel]~=job then return end
      ws.jobs[channel]=nil
      handlers.done(result.code,job.error or result.stderr or '')
    end)
  end)
  if ok then job.handle=handle else ws.jobs[channel]=nil; handlers.done(2,tostring(handle)) end
end
return M
