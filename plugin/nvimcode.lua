if vim.g.loaded_nvimcode then return end
vim.g.loaded_nvimcode = true
local workspace = require('nvimcode.workspace')
vim.api.nvim_create_user_command('NvimCode', function(args)
  workspace.open(args.args ~= '' and args.args or vim.fn.getcwd())
end, { nargs = '?', complete = 'dir' })
vim.api.nvim_create_user_command('NvimCodeClose', function() workspace.close() end, {})
local actions={
  NvimCodeFind=function(ws) require('nvimcode.search.buffer').start(ws) end,
  NvimCodeGrep=function(ws) require('nvimcode.search.workspace').start(ws) end,
  NvimCodeFindFile=function(ws) require('nvimcode.search.files').start(ws) end,
  NvimCodeTree=function(ws)
    require('nvimcode.layout').show_left(ws,'tree')
    vim.api.nvim_set_current_win(ws.left)
  end,
  NvimCodeFiles=function(ws)
    require('nvimcode.layout').show(ws,'right')
    require('nvimcode.documents').render_open(ws)
    vim.api.nvim_set_current_win(ws.right)
  end,
}
for name,action in pairs(actions) do
  vim.api.nvim_create_user_command(name,function()
    local ws=workspace.tabs[vim.api.nvim_get_current_tabpage()]
    if ws then action(ws) end
  end,{})
end

require('nvimcode.commands').install()

local function colors()
  local light=vim.o.background=='light'
  local function define(name,fg,cterm)
    vim.api.nvim_set_hl(0,name,{default=true,fg=fg,ctermfg=cterm})
  end
  define('NvimCodeDirectory',light and '#333333' or '#ffffff',light and 236 or 255)
  define('NvimCodeFile',light and '#606060' or '#c4c4c4',light and 240 or 251)
  define('NvimCodePath',light and '#797979' or '#ababab',light and 243 or 248)
  define('NvimCodeModified',light and '#ad2323' or '#ff7777',light and 124 or 210)
end
colors()
vim.api.nvim_create_autocmd('ColorScheme',{callback=colors})
