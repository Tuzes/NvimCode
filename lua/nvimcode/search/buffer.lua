local api=vim.api
local M={}
local function pattern(query) return [[\c\V]]..vim.fn.escape(query,[[\]]) end
function M.start(ws)
  local buf=api.nvim_win_get_buf(ws.center)
  local original=api.nvim_win_call(ws.center,vim.fn.winsaveview)
  local ns=api.nvim_create_namespace('NvimCodeFind'..ws.tab)
  local hits,index,version={},0,0
  local prompt
  local function select_hit()
    if not api.nvim_buf_is_valid(buf) or not api.nvim_win_is_valid(ws.center) then return end
    api.nvim_buf_clear_namespace(buf,ns,0,-1)
    local hit=hits[index]
    if hit and api.nvim_win_get_buf(ws.center)==buf then
      api.nvim_buf_set_extmark(buf,ns,hit[1]-1,hit[2],{end_col=hit[3],hl_group='IncSearch'})
      api.nvim_win_set_cursor(ws.center,{hit[1],hit[2]})
    end
    if prompt and api.nvim_win_is_valid(prompt.win) then
      api.nvim_win_set_config(prompt.win,{title=#hits==0 and ' Find · No results ' or (' Find %d/%d '):format(index,#hits)})
    end
  end
  local function scan(query)
    version=version+1
    local generation=version
    hits,index={},0
    select_hit()
    if query=='' or not api.nvim_buf_is_valid(buf) then return end
    local tick=api.nvim_buf_get_changedtick(buf)
    local pat=pattern(query)
    local function batch(first)
      if version~=generation or not api.nvim_buf_is_valid(buf) then return end
      if api.nvim_buf_get_changedtick(buf)~=tick then scan(query); return end
      local count=api.nvim_buf_line_count(buf)
      local last=math.min(count,first+256)
      for n,line in ipairs(api.nvim_buf_get_lines(buf,first,last,false)) do
        local offset=0
        while offset<#line do
          local m=vim.fn.matchstrpos(line,pat,offset)
          if m[2]<0 then break end
          table.insert(hits,{first+n,m[2],m[3]})
          offset=m[3]
        end
      end
      if last<count then vim.schedule(function() batch(last) end); return end
      if #hits>0 then
        index=1
        for i,h in ipairs(hits) do
          if h[1]>original.lnum or (h[1]==original.lnum and h[2]>=original.col) then index=i; break end
        end
      end
      select_hit()
    end
    batch(0)
  end
  prompt=require('nvimcode.ui.query').open({anchor=ws.center,title='Find',change=scan,
    step=function(d) if #hits>0 then index=(index-1+d)%#hits+1; select_hit() end end,
    finish=function(accept)
      version=version+1
      if api.nvim_buf_is_valid(buf) then api.nvim_buf_clear_namespace(buf,ns,0,-1) end
      if api.nvim_win_is_valid(ws.center) then
        api.nvim_set_current_win(ws.center)
        if not accept and api.nvim_win_get_buf(ws.center)==buf then vim.fn.winrestview(original) end
      end
    end})
end
return M
