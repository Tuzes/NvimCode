local M={}
local previous_mouse
function M.refresh(ws)
  if ws.scrollbar and not ws.closed and vim.fn.exists(':ScrollViewRefresh')==2 then vim.cmd.ScrollViewRefresh() end
end
function M.attach(ws)
  if previous_mouse==nil then previous_mouse=vim.o.mouse; vim.o.mouse='a' end
  if vim.fn.exists(':ScrollViewRefresh')==0 then pcall(vim.cmd.packadd,'nvim-scrollview') end
  ws.scrollbar=vim.fn.exists(':ScrollViewRefresh')==2 or vim.g.loaded_scrollview==true or vim.g.loaded_scrollview==1
  if not ws.scrollbar then
    vim.notify_once('NvimCode: install nvim-scrollview for draggable scrollbars',vim.log.levels.INFO)
    return
  end
  vim.schedule(function()
    M.refresh(ws)
  end)
end
function M.detach()
  if previous_mouse~=nil and vim.o.mouse=='a' then vim.o.mouse=previous_mouse end
  previous_mouse=nil

end
return M
