import json
import os
from pathlib import Path
import subprocess
import sys


def main():
    dest = Path(os.environ["NVIMCODE_EVIDENCE"])
    base = Path(os.environ["NVIMCODE_FIXTURE"])
    if not sys.stdin.isatty():
        sys.exit("Physical input requires an interactive terminal.")
    print(Path("tests/manual.md").read_text())
    print(f"小夹具 {base/'sample workspace'}\n大夹具 {base/'scale'}\n截图目录 {dest}")
    input("按回车打开工作区 ")
    subprocess.run([os.environ.get("NVIMCODE_NVIM", "nvim"), "-n", "-i", "NONE",
                    "-u", "tests/minimal_init.lua", "-c",
                    "lua require('nvimcode.workspace').open(vim.env.NVIMCODE_FIXTURE..'/sample workspace')"],check=True)
    records = {}
    for name in ("layout", "editing", "search", "reveal", "clipboard", "scrollbar"):
        value = input(f"{name} [pass/fail/pending] ").strip().lower()
        records[name] = value if value in {"pass", "fail"} else "pending"
    (dest/"manual.json").write_text(json.dumps({"method":"physical","terminal":os.environ.get("TERM"),"checks":records},indent=2))
    return int(any(v != "pass" for v in records.values()))


if __name__=="__main__":
    sys.exit(main())
