local root=vim.fs.dirname(vim.fs.dirname(debug.getinfo(1,'S').source:sub(2)))
vim.opt.rtp:prepend(vim.fn.fnamemodify(root,':p'))
vim.o.swapfile=false
vim.o.shadafile='NONE'
vim.o.scrolloff=0
if vim.env.NVIMCODE_PROFILE=='full' and vim.env.NVIMCODE_SCROLLVIEW then
  vim.opt.rtp:prepend(vim.env.NVIMCODE_SCROLLVIEW)
  vim.g.scrollview_visibility='overflow'
  vim.g.scrollview_signs_on_startup={}
end
if vim.env.NVIMCODE_PROFILE=='fallback' then vim.g.loaded_clipboard_provider=0
elseif vim.env.DISPLAY then vim.g.clipboard='xclip' end
vim.cmd('filetype plugin indent on')
vim.cmd('syntax enable')
vim.cmd('runtime plugin/nvimcode.lua')
local tools={rg=vim.env.NVIMCODE_RG,fd=vim.env.NVIMCODE_FD}
if vim.env.NVIMCODE_PROFILE=='fallback' then tools.fd='/nonexistent/nvimcode-fd' end
require('nvimcode').setup({tools=tools})
