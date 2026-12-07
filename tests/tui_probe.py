"""Exercise the installed keyboard and mouse mappings in an X11 terminal."""
import json
import os
from pathlib import Path
import subprocess
import tempfile
import time


def run():
    nvim = os.environ.get("NVIMCODE_NVIM", "nvim")
    fallback=os.environ.get("NVIMCODE_PROFILE")=="fallback"
    fixture = Path(os.environ["NVIMCODE_FIXTURE"])
    root = fixture / "sample workspace"
    evidence = Path(os.environ["NVIMCODE_EVIDENCE"])
    evidence.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as temp:
        sock = str(Path(temp) / "nvim.sock")
        terminal = subprocess.Popen([
            "xterm", "-title", "NvimCode QA", "-geometry", "120x40", "-b", "0",
            "-bw", "0", "+sb", "-xrm", "XTerm*modifyOtherKeys: "+("0" if fallback else "2"), "-e",
            nvim, "--listen", sock, "-n", "-i", "NONE", "-u", "tests/minimal_init.lua",
            "-c", "lua require('nvimcode.workspace').open(vim.env.NVIMCODE_FIXTURE..'/sample workspace')",
        ])
        try:
            def shell(*args):
                return subprocess.check_output(args, timeout=5, stderr=subprocess.PIPE).decode().strip()

            def lua(expr):
                call = "luaeval('" + expr.replace("'", "''") + "')"
                return shell(nvim, "--server", sock, "--remote-expr", call)

            def until(fn):
                end = time.monotonic() + 6
                last = None
                while time.monotonic() < end:
                    try:
                        last = fn()
                        if last:
                            return last
                    except (subprocess.SubprocessError, ValueError) as err:
                        last = err
                    time.sleep(.05)
                raise AssertionError(f"timed out at {fn.__code__.co_firstlineno}: {last}")

            ws = "require('nvimcode.workspace').tabs[vim.api.nvim_get_current_tabpage()]"
            until(lambda: Path(sock).exists() and lua(ws+".center") != "")
            window = shell("xdotool","search","--name","^NvimCode QA$").splitlines()[-1]
            shell("xdotool","windowfocus",window)
            geometry = dict(s.split("=") for s in shell("xdotool","getwindowgeometry","--shell",window).splitlines())
            width,height = int(geometry["WIDTH"])/120,int(geometry["HEIGHT"])/40

            def send_keys(*keys):
                shell("xdotool","key","--clearmodifiers",*keys)
                time.sleep(.12)

            def type_text(text):
                shell("xdotool","type","--clearmodifiers","--delay","10",text)

            def point(row,col):
                shell("xdotool","mousemove","--window",window,str(int((col-.5)*width)),str(int((row-.5)*height)))

            def click(side,line,button=1):
                pos=json.loads(lua(f"vim.json.encode(vim.fn.screenpos({ws}.{side},{line},1))"))
                assert pos["row"]>0,pos
                point(pos["row"],pos["col"]+1)
                shell("xdotool","click",str(button))
                time.sleep(.25)

            def right_click(side,line):
                click(side,line,3)

            def drag(row,col,target):
                point(row,col)
                time.sleep(.1)
                shell("xdotool","mousedown","1")
                time.sleep(.12)
                direction=1 if target>row else -1
                for y in range(row,target+direction,direction):
                    point(y,col)
                    time.sleep(.025)
                shell("xdotool","mouseup","1")

            def shot(name):
                shell("import","-window",window,str(evidence/name))

            def current():
                return lua("vim.api.nvim_buf_get_name(0)")

            def open_file(name):
                send_keys("ctrl+p")
                until(lambda: lua("vim.bo.filetype")=="nvimcodepanel")
                type_text(name)
                assert lua(f"({ws}.jobs and {ws}.jobs.files) and 1 or 0")=="0"
                send_keys("Return")
                time.sleep(.35)
                send_keys("Return")

            for name,ft in ([] if fallback else [("zeta.py","python"),("alpha.kt","kotlin"),("demo.cpp","cpp"),("demo.c","c")]):
                open_file(name)
                until(lambda:lua("vim.bo.filetype")==ft)
                assert lua("vim.fn.synIDattr(vim.fn.synID(1,assert(vim.api.nvim_get_current_line():find('sample',1,true)),1),'name')")!=""
            open_file("ModelResponse")
            until(lambda: current()==str(root/"src/a/ModelResponse.java"))
            assert lua("vim.fn.synIDattr(vim.fn.synID(3,24,1),'name')")!=""
            send_keys("ctrl+p")
            type_text("ModelResponse")
            send_keys("Return")
            def selected_result():
                return lua("""(function()
                    for _,w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
                        if vim.api.nvim_win_get_config(w).relative ~= '' then
                            local buf=vim.api.nvim_win_get_buf(w)
                            local line=vim.api.nvim_win_get_cursor(w)[1]
                            local value=vim.api.nvim_buf_get_lines(buf,line-1,line,false)[1]
                            if value and value:sub(1,2)=='> ' then return value:sub(3) end
                        end
                    end
                end)()""".replace("\n"," "))
            until(lambda: selected_result()=="src/a/ModelResponse.java")
            send_keys("Down")
            until(lambda: selected_result()=="src/b/ModelResponse.java")
            send_keys("Up")
            until(lambda: selected_result()=="src/a/ModelResponse.java")
            send_keys("Down","Return")
            until(lambda: current()==str(root/"src/b/ModelResponse.java"))
            if fallback:
                send_keys("ctrl+f")
                type_text("modelresponse")
                until(lambda:lua(f"vim.api.nvim_win_get_cursor({ws}.center)[1]")=="2")
                send_keys("Escape")
                send_keys("backslash","shift+f")
                until(lambda:lua(ws+".left_mode")=="search")
                type_text("ModelResponse")
                until(lambda:lua(ws+".search.total")=="5")
                (evidence/"terminal.json").write_text(json.dumps({"method":"X11 XTEST","terminal":"xterm","grep_fallback":"<leader>F","hits":5,"passed":True}))
                return
            # Exercise editing and native mouse selection in the same terminal.
            send_keys("G","o")
            type_text("x")
            send_keys("Tab")
            type_text("Z")
            send_keys("Escape")
            assert lua("vim.api.nvim_get_current_line()")=="x    Z"
            send_keys("o")
            type_text("    if (a) {")
            send_keys("Return")
            type_text("Z")
            send_keys("Escape")
            assert lua("vim.json.encode(vim.api.nvim_get_current_line())")=='"    Z"'
            send_keys("o")
            type_text("modelresponse")
            send_keys("Escape")
            send_keys("g","g")
            send_keys("ctrl+f")
            type_text("modelresponse")
            until(lambda: lua(f"vim.api.nvim_win_get_cursor({ws}.center)[1]")=="2")
            send_keys("Down")
            until(lambda:int(lua(f"vim.api.nvim_win_get_cursor({ws}.center)[1]"))>2)
            send_keys("Up")
            until(lambda:lua(f"vim.api.nvim_win_get_cursor({ws}.center)[1]")=="2")
            send_keys("Escape")
            shot("layout.png")
            point(2,31)
            shell("xdotool","mousedown","1")
            time.sleep(.1)
            point(2,38)
            time.sleep(.1)
            shell("xdotool","mouseup","1")
            until(lambda:lua("vim.fn.mode()") in {"v","V"})
            send_keys("Escape")
            send_keys("colon"); type_text("find"); send_keys("Return")
            until(lambda: lua(ws+".left_mode")=="search")
            type_text("ModelResponse")
            until(lambda: lua(ws+".search.total")=="5")
            send_keys("Return")
            shot("search-small.png")
            hit_row=int(lua(f"(function() for i,v in pairs({ws}.result_rows) do if v.col==37 then return i end end end)()"))
            click("left",hit_row)
            until(lambda:lua(f"vim.api.nvim_win_get_cursor({ws}.center)[2]")=="37")
            def doc_row(suffix):
                expr=f"(function() for i,d in ipairs({ws}.open_rows) do if vim.endswith(d.path,{json.dumps(suffix)}) then return i end end end)()"
                return int(lua(expr))
            click("right",doc_row("/src/a/ModelResponse.java"))
            path=str(root/"src/a/ModelResponse.java")
            until(lambda: lua(ws+".selected")==path and current()==path)
            click("right",doc_row("/src/b/ModelResponse.java"))
            path=str(root/"src/b/ModelResponse.java")
            until(lambda: lua(ws+".selected")==path and current()==path)
            shot("reveal.png")

            def tree_row(path):
                expr=f"(function() for i,n in ipairs({ws}.tree_rows) do if n.path=={json.dumps(str(path),ensure_ascii=False)} then return i end end end)()"
                return int(lua(expr))
            click("left",tree_row(root/"docs"))
            click("center",2)
            copied=root/"docs/含 空格.txt"
            def double_click(side,line):
                pos=json.loads(lua(f"vim.json.encode(vim.fn.screenpos({ws}.{side},{line},1))"))
                point(pos["row"],pos["col"]+1)
                shell("xdotool","click","--repeat","2","--delay","65","1")
            double_click("left",until(lambda:tree_row(copied)))
            until(lambda: shell("xclip","-selection","clipboard","-o")==str(copied))
            assert current()==path
            right_click("left",tree_row(root/"docs"))
            send_keys("Escape")
            assert shell("xclip","-selection","clipboard","-o")==str(copied)
            click("center",2)
            (evidence.parent/"T11"/"double-click.json").write_text(json.dumps({"expected":str(copied),"actual":shell("xclip","-selection","clipboard","-o"),"focus":current()},ensure_ascii=False))
            double_click("right",doc_row("/src/b/ModelResponse.java"))
            until(lambda:lua(f"(function() for _,d in ipairs({ws}.open_rows) do if vim.endswith(d.path,'src/b/ModelResponse.java') then return 0 end end return 1 end)()")=="1")
            open_file("ModelResponse")
            send_keys("ctrl+p"); type_text("ModelResponse"); send_keys("Return")
            time.sleep(.35); send_keys("Down","Return")
            until(lambda:current()==path)
            assert lua("vim.bo.modified and 1 or 0")=="1"
            send_keys("ctrl+s")
            until(lambda:lua("vim.bo.modified and 1 or 0")=="0")
            assert "x    Z" in Path(path).read_text()
            open_file("long.txt")
            until(lambda: current()==str(root/"docs/long.txt"))
            def top():
                return int(lua(f"vim.api.nvim_win_call({ws}.center,function() return vim.fn.line('w0') end)"))
            def bar():
                expr="(function() for _,w in ipairs(vim.api.nvim_list_wins()) do local c=vim.api.nvim_win_get_config(w); if c.relative~='' and c.width==1 then return vim.json.encode(vim.api.nvim_win_get_position(w)) end end end)()"
                val=lua(expr)
                return json.loads(val) if val.startswith("[") else None
            send_keys("g","g")
            for _ in range(10):
                send_keys("Down")
            cursor=lua("vim.fn.line('.')")
            point(10,55)
            initial_top=top()
            shell("xdotool","click","5")
            until(lambda: top()>initial_top)
            assert lua("vim.fn.line('.')")==cursor
            shell("xdotool","click","4")
            until(lambda: top()==initial_top)
            pos=until(bar)
            before=top()
            shot("scroll-before.png")
            drag(pos[0]+1,pos[1]+1,19)
            until(lambda: top()>before)
            middle=top()
            shot("scroll-after.png")
            time.sleep(.5)
            pos=until(bar)
            drag(pos[0]+1,pos[1]+1,4)
            until(lambda: top()<middle)
            held=top()
            time.sleep(.2)
            assert top()==held
            assert lua("vim.bo.modified and 1 or 0")=="0"
            pos_before=lua(f"vim.json.encode(vim.api.nvim_win_get_cursor({ws}.center))")
            click("right",doc_row("/src/b/ModelResponse.java"))
            click("right",doc_row("/docs/long.txt"))
            until(lambda:lua(f"vim.json.encode(vim.api.nvim_win_get_cursor({ws}.center))")==pos_before and top()==held)
            for name,data in [
                ("drag.json",{"before":before,"down":middle,"up":top()}),
                ("clicks.json",{"right_list":path,"tree_copy":str(copied),"center_focus":True}),
            ]:
                (evidence.parent/"T10"/name).write_text(json.dumps(data,ensure_ascii=False))
            lua("require('nvimcode.workspace').open(vim.env.NVIMCODE_FIXTURE..'/scale').center")
            send_keys("colon"); type_text("find"); send_keys("Return")
            type_text("ModelResponse")
            until(lambda:lua(ws+".search.total")=="1947")
            send_keys("Return")
            shot("search.png")
            # Overflow both sidebars and verify their own one-column thumb moves the viewport.
            lua(f"(function() local w={ws}; for i=0,54 do local b=vim.fn.bufadd(w.root..('/f%03d.txt'):format(i)); vim.fn.bufload(b); vim.bo[b].buflisted=true; w.docs[b]=true end; require('nvimcode.documents').render_open(w); vim.cmd.ScrollViewRefresh(); return 1 end)()")
            for side in ("left","right"):
                def sidebar_thumb():
                    expr=f"(function() local owner={ws}.{side}; local col=vim.api.nvim_win_get_position(owner)[2]+vim.api.nvim_win_get_width(owner)-1; for _,w in ipairs(vim.api.nvim_list_wins()) do local c=vim.api.nvim_win_get_config(w); local p=vim.api.nvim_win_get_position(w); if c.relative~='' and c.width==1 and p[2]==col then return vim.json.encode(p) end end end)()"
                    val=lua(expr)
                    return json.loads(val) if val.startswith("[") else None
                pos=until(sidebar_thumb)
                before=int(lua(f"vim.api.nvim_win_call({ws}.{side},function() return vim.fn.line('w0') end)"))
                drag(pos[0]+1,pos[1]+1,18)
                until(lambda:int(lua(f"vim.api.nvim_win_call({ws}.{side},function() return vim.fn.line('w0') end)"))>before)
            (evidence/"terminal.json").write_text(json.dumps({"terminal":"xterm","method":"X11 XTEST","dimensions":[120,40],"keys":["Ctrl+F",":find","Ctrl+P"],"checks":{name:"pass" for name in ("layout","editing","search","reveal","clipboard","scrollbar")},"passed":True}))
        finally:
            terminal.terminate()
            terminal.wait(timeout=5)


if __name__=="__main__":
    run()
