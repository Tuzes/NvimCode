if vim.fn.has('nvim-0.11.5') == 0 then
  io.stderr:write('NvimCode requires Neovim 0.11.5 or newer\n')
  vim.cmd('cquit 2')
end

local root = vim.env.NVIMCODE_ROOT
vim.opt.runtimepath:prepend(root)
local scrollview = vim.fs.joinpath(root, 'vendor', 'nvim-scrollview')
if vim.fn.isdirectory(scrollview) == 1 then
  vim.opt.runtimepath:prepend(scrollview)
  vim.g.scrollview_visibility = 'overflow'
  vim.g.scrollview_signs_on_startup = {}
end

local config = vim.fs.joinpath(vim.fn.stdpath('config'), 'init.lua')
if vim.fn.filereadable(config) == 1 then dofile(config) end
