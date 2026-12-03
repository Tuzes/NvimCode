import os, pathlib, tempfile, subprocess,json
with tempfile.TemporaryDirectory() as tmp:
    base=pathlib.Path(tmp)
    root=base/'project'
    root.mkdir()
    a=root/'a.txt';a.write_text('original\n')
    b=root/'b.txt';b.write_text('b\n')
    env=dict(os.environ,NVIMCODE_HISTORY_DIR=str(base/'history'),QA_ROOT=str(root))
    def run(code):
        prefix="""local w=require('nvimcode.workspace').open(vim.env.QA_ROOT); local d=require('nvimcode.documents'); local function open(name) assert(d.open_target(w,{path=w.root..'/'..name..'.txt'})) end; local function ex(cmd) vim.api.nvim_feedkeys(vim.keycode(':'..cmd..'<CR>'),'xt',false) end; """
        script=base/'run.lua'
        script.write_text('local ok,e=xpcall(function() '+prefix+code+' end,debug.traceback); if not ok then print(e);vim.cmd("cquit 1") end;vim.cmd("cquit 2")')
        p=subprocess.run([os.environ.get('NVIMCODE_NVIM','nvim'),'--headless','-u','tests/minimal_init.lua','-n','-i','NONE','-c','luafile '+str(script)],env=env,capture_output=True,timeout=5)
        assert p.returncode==0,(p.returncode,p.stderr)
    run("open('a');vim.api.nvim_buf_set_lines(0,0,-1,false,{'draft'});open('b');ex('qqq')")
    assert a.read_text()=='original\n'
    run("assert(#d.list_open(w)==2);open('a');assert(vim.api.nvim_get_current_line()=='draft' and vim.bo.modified);ex('save');assert(not vim.bo.modified);vim.api.nvim_buf_set_lines(0,0,-1,false,{'discard'});ex('!qqq!')")
    assert a.read_text()=='draft\n'
    run("open('a');assert(vim.api.nvim_get_current_line()=='draft' and not vim.bo.modified);vim.api.nvim_buf_set_lines(0,0,-1,false,{'saved'});ex('wqqq')")
    assert a.read_text()=='saved\n'
    run("for n=1,32 do local dir=w.root..'/w'..n;vim.fn.mkdir(dir,'p');require('nvimcode.workspace').open(dir) end;ex('qqq')")
    records=[json.loads(f.read_text()) for f in (base/'history').glob('*.json')]
    assert len(records)==30 and {r['root'] for r in records}=={str(root/('w'+str(n))) for n in range(3,33)}
    print('30-workspace retention OK')
    print('restart, hidden edits, :qqq, :save, :!qqq!, :wqqq OK')
