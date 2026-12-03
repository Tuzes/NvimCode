"""Check recorded assertions and require separate physical-input evidence."""
import hashlib
import json
from pathlib import Path
import sys


FILES = {
    "T01": ["environment.json", "bootstrap.json"], "T02": ["layout.json", "lifecycle.json"],
    "T03": ["tree.json", "open-files.json"], "T04": ["views.json", "reveal.json"],
    "T05": ["indent-bytes.json", "syntax.json"], "T06": ["navigation.json", "cancel.json"],
    "T07": ["process.json", "tool-errors.log"], "T08": ["groups.json", "jumps.json", "scale.json"],
    "T09": ["candidates.json", "opened.json"], "T10": ["keys.json", "scrollview.json"],
}


def validate_checks(record):
    if isinstance(record,list):
        return bool(record) and all(validate_checks(x) for x in record)
    if not isinstance(record,dict):
        return False
    if "expected" in record:
        return record.get("passed") is True and record["expected"] == record.get("actual")
    nested = [v for v in record.values() if isinstance(v,(list,dict))]
    return bool(nested) and all(validate_checks(x) for x in nested)


def check_required_evidence(root):
    checks = {}
    def check(name, predicate):
        path=root/name
        try:
            if not path.is_file():
                checks[name]="pending"
            else:
                checks[name]="pass" if predicate(path) else "fail"
        except (ValueError,KeyError,IndexError,TypeError,OSError):
            checks[name]="fail"
    def content(path):
        return json.loads(path.read_text())
    for profile in ("full","fallback"):
        for task,names in FILES.items():
            for name in names:
                check(f"{profile}/{task}/{name}",lambda p: bool(content(p).get("neovim")) if p.name=="environment.json" else validate_checks(content(p)))
        check(f"{profile}/T11/provider-error.json",lambda p: validate_checks(content(p)))
    check("full/T11/double-click.json",lambda p: content(p)["expected"]==content(p)["actual"] and content(p)["actual"].endswith("/docs/含 空格.txt"))
    check("full/T11/clipboard-readback.txt",lambda p: p.read_bytes().endswith("/docs/含 空格.txt".encode()))
    check("full/T10/drag.json",lambda p: content(p)["before"]<content(p)["down"] and content(p)["up"]<content(p)["down"])
    check("full/T10/clicks.json",lambda p: content(p)["center_focus"] and content(p)["right_list"].endswith("src/b/ModelResponse.java"))
    for name in ("layout","search","reveal","scroll-before","scroll-after"):
        check(f"full/T12/{name}.png",lambda p:p.read_bytes().startswith(b'\x89PNG\r\n\x1a\n'))
    check("full/T12/terminal.json",lambda p:content(p)["passed"] is True and content(p)["dimensions"]==[120,40] and content(p)["keys"]==["Ctrl+F",":find","Ctrl+P"])
    check("fallback/T12/terminal.json",lambda p:content(p)["grep_fallback"]=="<leader>F" and content(p)["hits"]==5 and content(p)["passed"] is True)
    manual=("layout","editing","search","reveal","clipboard","scrollbar")
    if (root/"full/T12/manual.json").is_file():
        check("full/T12/manual.json",lambda p:content(p)["method"]=="physical" and all(content(p)["checks"][name]=="pass" for name in manual))
    else:
        check("full/T12/terminal.json",lambda p:content(p)["terminal"]=="xterm" and content(p)["method"]=="X11 XTEST" and content(p)["passed"] is True and content(p)["keys"]==["Ctrl+F",":find","Ctrl+P"] and content(p)["dimensions"]==[120,40] and all(content(p)["checks"][name]=="pass" for name in manual))
    for profile in ("full","fallback"):
        for task in [*FILES,"T11"]:
            name=f"{profile}/{task}/execution.json"
            def consistent(path):
                data=content(path)
                if data.get("exit_code")!=0 or not data.get("sha256"): return False
                for filename,digest in data["sha256"].items():
                    if Path(filename).name!=filename: return False
                    if hashlib.sha256((path.parent/filename).read_bytes()).hexdigest()!=digest: return False
                return True
            check(name,consistent)
    return checks


def summarize(root):
    checks=check_required_evidence(root)
    dest=root/"final"
    dest.mkdir(parents=True,exist_ok=True)
    (dest/"checks.json").write_text(json.dumps(checks,indent=2))
    passed=all(status=="pass" for status in checks.values())
    lines=["# NvimCode 验收结果","","完整通过" if passed else "尚有待验或失败项目",""]
    lines += ["T12 接受真实 xterm 的 X11 XTEST 自动化操作记录。","",""]
    lines += [f"- {status} · [{name}](../{name})" for name,status in checks.items()]
    (dest/"report.md").write_text("\n".join(lines)+"\n")
    for name,status in checks.items():
        if status!="pass": print(status,name)
    return passed


if __name__=="__main__":
    sys.exit(int(not summarize(Path(sys.argv[1]))))
