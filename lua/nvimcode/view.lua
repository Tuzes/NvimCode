local api = vim.api
local M = {}
function M.save(ws, buf)
  if api.nvim_win_is_valid(ws.center) and api.nvim_win_get_buf(ws.center) == buf then
    ws.views[buf] = api.nvim_win_call(ws.center, vim.fn.winsaveview)
  end
end
function M.restore(ws, buf)
  local view = ws.views[buf]
  if view then
    local target=vim.deepcopy(view)
    target.lnum=math.min(target.lnum,api.nvim_buf_line_count(buf))
    target.topline=math.min(target.topline,target.lnum)
    local line=api.nvim_buf_get_lines(buf,target.lnum-1,target.lnum,false)[1]
    target.col=math.min(target.col,math.max(0,#line-1))
    while target.col>0 and line:byte(target.col+1)>=128 and line:byte(target.col+1)<192 do target.col=target.col-1 end
    api.nvim_win_call(ws.center, function() vim.fn.winrestview(target) end)
  end
end
return M
