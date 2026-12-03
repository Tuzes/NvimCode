local function main()
  vim.o.columns=120
  vim.o.lines=40
  local ctx={base=vim.env.NVIMCODE_FIXTURE,profile=vim.env.NVIMCODE_PROFILE,dir=vim.env.NVIMCODE_EVIDENCE}
  ctx.root=vim.fs.joinpath(ctx.base,'sample workspace')
  function ctx.check(name,expected,actual)
    assert(vim.deep_equal(expected,actual),name..' expected '..vim.inspect(expected)..', got '..vim.inspect(actual))
    return {check=name,expected=expected,actual=actual,passed=true}
  end
  function ctx.save(name,value)
    vim.fn.writefile({vim.json.encode(value)},vim.fs.joinpath(ctx.dir,name))
  end
  function ctx.open() return require('nvimcode.workspace').open(ctx.root) end
  function ctx.wait(fn) assert(vim.wait(5000,fn,10),'Timed out waiting for result') end
  function ctx.target(ws,path)
    assert(require('nvimcode.documents').open_target(ws,{path=vim.fs.joinpath(ctx.root,path)}))
  end
  dofile('tests/cases/'..vim.env.NVIMCODE_TASK..'.lua').run(ctx)
end
local ok,err=xpcall(main,debug.traceback)
if not ok then io.stderr:write(err..'\n'); vim.cmd('cquit 1') end
vim.cmd('qa!')
