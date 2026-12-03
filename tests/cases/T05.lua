return {run=function(c)
  local w=c.open()
  local api=vim.api
  local syntax={}
  for _,sample in ipairs({{'src/a/ModelResponse.java','java',3,'中文'},{'lang/zeta.py','python'},{'lang/alpha.kt','kotlin'},{'lang/demo.c','c'},{'lang/demo.cpp','cpp'}}) do
    c.target(w,sample[1])
    local row=sample[3] or 1
    local line=api.nvim_buf_get_lines(0,row-1,row,false)[1]
    local col=assert(line:find(sample[4] or 'sample',1,true))
    local group=vim.fn.synIDattr(vim.fn.synID(row,col,1),'name')
    table.insert(syntax,{filetype=c.check('filetype',sample[2],vim.bo.filetype),highlight=c.check('highlight present',true,group~=''),group=group})
  end
  c.save('syntax.json',syntax)
  local function insert(line,keys)
    api.nvim_buf_set_lines(0,0,-1,false,{line})
    api.nvim_feedkeys(vim.keycode('A'..keys..'<Esc>'),'xt',false)
    return api.nvim_get_current_line()
  end
  c.save('indent-bytes.json',{c.check('nonaligned tab','x    Z',insert('x','<Tab>Z')),c.check('inherit indent','    Z',insert('    if (a) {','<CR>Z'))})
end}
