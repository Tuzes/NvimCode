local api=vim.api
local M={}
function M.open(ws,choose)
  local buf=api.nvim_create_buf(false,true)
  vim.bo[buf].bufhidden='wipe'
  vim.bo[buf].filetype='nvimcodepanel'
  local win=api.nvim_open_win(buf,false,{relative='win',win=ws.center,row=3,col=0,width=math.max(10,math.min(70,api.nvim_win_get_width(ws.center)-3)),height=math.max(1,math.min(12,api.nvim_win_get_height(ws.center)-5)),style='minimal',border='single'})
  local picker={items={},index=1,win=win}
  vim.wo[win].cursorline=true
  local function row(index)
    local marker=index==picker.index and "> " or "  "
    return marker..vim.fn.strtrans(picker.items[index])
  end
  function picker.render(items,status)
    if not api.nvim_win_is_valid(win) then return end
    picker.items=items
    picker.index=math.min(math.max(1,#items),picker.index)
    local lines={}
    for i=1,#items do lines[i]=row(i) end
    if #lines==0 then lines[1]=status or 'No files' end
    api.nvim_buf_set_lines(buf,0,-1,false,lines)
    api.nvim_win_set_cursor(win,{picker.index,0})
  end
  function picker.selected() return picker.items[picker.index] end
  function picker.step(d)
    if #picker.items==0 then return end
    local previous=picker.index
    picker.index=(previous-1+d)%#picker.items+1
    if previous==picker.index then return end
    api.nvim_buf_set_lines(buf,previous-1,previous,false,{row(previous)})
    api.nvim_buf_set_lines(buf,picker.index-1,picker.index,false,{row(picker.index)})
    api.nvim_win_set_cursor(win,{picker.index,0})
  end
  vim.keymap.set('n','<LeftRelease>',function()
    local p=vim.fn.getmousepos()
    if p.winid==win and picker.items[p.line] then picker.index=p.line; choose() end
  end,{buffer=buf})
  return picker
end
return M
