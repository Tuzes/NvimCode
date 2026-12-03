local api=vim.api
local M={}
function M.open(opts)
  local buf=api.nvim_create_buf(false,true)
  vim.bo[buf].bufhidden='wipe'
  vim.bo[buf].filetype='nvimcodepanel'
  local width=math.max(10, math.min(56,api.nvim_win_get_width(opts.anchor)-4))
  local win=api.nvim_open_win(buf,true,{relative='win',win=opts.anchor,row=0,col=0,width=width,height=1,border='single',title=' '..opts.title..' ',style='minimal'})
  local closed=false
  local function finish(accept)
    if closed then return end
    closed=true
    vim.cmd.stopinsert()
    if api.nvim_win_is_valid(win) then api.nvim_win_close(win,true) end
    opts.finish(accept)
  end
  local initial=opts.initial or ''
  api.nvim_buf_set_lines(buf,0,-1,false,{initial})
  api.nvim_win_set_cursor(win,{1,#initial})
  api.nvim_create_autocmd({'TextChanged','TextChangedI'},{buffer=buf,callback=function()
    if not closed then opts.change(api.nvim_buf_get_lines(buf,0,1,false)[1] or '') end
  end})
  api.nvim_create_autocmd('BufWipeout',{buffer=buf,once=true,callback=function()
    if not closed then closed=true; vim.schedule(function() opts.finish(false) end) end
  end})
  for key,fn in pairs({['<Esc>']=function() finish(false) end,['<CR>']=function()
      local value=api.nvim_buf_get_lines(buf,0,1,false)[1] or ''
      if not opts.submit or opts.submit(value) then finish(true) end
    end,
    ['<Up>']=function() if opts.step then opts.step(-1) end end,
    ['<Down>']=function() if opts.step then opts.step(1) end end}) do
    vim.keymap.set({'n','i'},key,fn,{buffer=buf})
  end
  opts.change(initial)
  vim.cmd.startinsert({bang=true})
  return {win=win,close=finish}
end
return M
