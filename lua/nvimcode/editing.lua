local api = vim.api
local M = {}
local saved = {}
local options = { expandtab=true, tabstop=4, shiftwidth=4, softtabstop=4,
  autoindent=true, copyindent=true, smartindent=false, cindent=false, indentexpr='' }
function M.apply_indent(buf)
  for key,value in pairs(options) do vim.bo[buf][key]=value end
end
function M.attach(buf)
  if saved[buf] or vim.bo[buf].buftype ~= '' then return end
  local state = {opts={}}
  saved[buf] = state
  api.nvim_buf_call(buf,function()
    state.tab = vim.fn.maparg('<Tab>','i',false,true)
    for key,value in pairs(options) do
      state.opts[key] = vim.bo[buf][key]
    end
    M.apply_indent(buf)
    vim.keymap.set('i','<Tab>','<Space><Space><Space><Space>',{buffer=buf})
  end)
end
function M.detach(buf)
  local state=saved[buf]
  saved[buf]=nil
  if not state or not api.nvim_buf_is_loaded(buf) then return end
  api.nvim_buf_call(buf,function()
    for key,value in pairs(state.opts) do
      if vim.bo[buf][key]==options[key] then vim.bo[buf][key]=value end
    end
    pcall(vim.keymap.del,'i','<Tab>',{buffer=buf})
    if state.tab.buffer==1 then vim.fn.mapset('i',false,state.tab) end
  end)
end
return M
