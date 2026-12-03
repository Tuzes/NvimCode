local api = vim.api
local M = {}
local function panel(ws, side, width, floating)
  local buf = ws.panels[side]
  if not buf or not api.nvim_buf_is_valid(buf) then
    buf = api.nvim_create_buf(false, true)
    ws.panels[side] = buf
    vim.bo[buf].filetype = 'nvimcodepanel'
    vim.b[buf].nvimcode_role = side
    vim.bo[buf].modifiable = false
    local function activate(row)
      if side=='left' and ws.left_mode=='search' then require('nvimcode.ui.results').activate_row(ws,row)
      elseif side=='left' then require('nvimcode.tree').activate(ws,row)
      else
        local doc=(ws.open_rows or {})[row]
        if doc then require('nvimcode.documents').activate_from_list(ws,doc.buf) end
      end
    end
    if side=='left' then
      vim.keymap.set('n','y',function()
        local node=require('nvimcode.tree').node_at(ws,api.nvim_win_get_cursor(0)[1])
        if ws.left_mode=='tree' and node and not node.dir then require('nvimcode.clipboard').copy_path(node.path) end
      end,{buffer=buf})
    end
    vim.keymap.set('n','<CR>',function() activate(api.nvim_win_get_cursor(0)[1]) end,{buffer=buf})
  end
  local config={split=side,win=ws.center,width=width}
  if floating then
    local w=api.nvim_win_get_width(ws.center)
    config={relative='win',win=ws.center,width=math.min(width,w),height=math.max(1,api.nvim_win_get_height(ws.center)-2),
      row=0,col=side=='right' and math.max(0,w-width) or 0,style='minimal',border='single'}
  end
  local win=api.nvim_open_win(buf,false,config)
  vim.wo[win].winfixwidth = true
  vim.wo[win].number = false
  vim.wo[win].relativenumber = false
  vim.wo[win].signcolumn = 'no'
  vim.wo[win].wrap = false
  vim.wo[win].winbar = side == 'left' and ' Explorer' or ' Open Editors'
  return win
end
function M.show(ws,side)
  if not ws[side] or not api.nvim_win_is_valid(ws[side]) then
    ws[side]=panel(ws,side,side=='left' and 28 or 26,true)
  end
  return ws[side]
end
function M.show_left(ws,mode)
  M.show(ws,'left')
  ws.left_mode=mode
  vim.wo[ws.left].winbar=mode=='tree' and ' Explorer' or ' Search'
  if mode=='tree' then require('nvimcode.tree').render(ws) else require('nvimcode.ui.results').render(ws) end
end
function M.resize(ws)
  if not api.nvim_win_is_valid(ws.center) then return end
  for _, side in ipairs({'right', 'left'}) do
    local wanted = vim.o.columns >= (side == 'right' and 104 or 77)
    local win = ws[side]
    if wanted and win and api.nvim_win_is_valid(win) and api.nvim_win_get_config(win).relative~='' then
      api.nvim_win_close(win,true)
      win=nil
    end
    if wanted and not (win and api.nvim_win_is_valid(win)) then
      ws[side] = panel(ws, side, side == 'left' and 28 or 26)
    elseif not wanted and win and api.nvim_win_is_valid(win) then
      api.nvim_win_close(win, true)
      ws[side] = nil
    end
  end
  for side, width in pairs({left = 28, right = 26}) do
    if ws[side] and api.nvim_win_is_valid(ws[side]) then api.nvim_win_set_width(ws[side], width) end
  end
  if ws.left_mode=='tree' then require('nvimcode.tree').render(ws)
  elseif ws.search then require('nvimcode.ui.results').render(ws) end
  require('nvimcode.documents').render_open(ws)
  require('nvimcode.scrollbar').refresh(ws)
end
M.mount = M.resize
return M
