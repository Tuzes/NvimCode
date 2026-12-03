"""Generate isolated workspaces used by the NvimCode acceptance suite."""
from pathlib import Path
import sys


def make_small(parent):
    root = parent / "sample workspace"
    files = {
        "src/a/ModelResponse.java": 'package a;\npublic class ModelResponse {\n    String s = "中文 ModelResponse modelresponse";\n}\n',
        "src/b/ModelResponse.java": "package b;\npublic class ModelResponse {}\n",
        "docs/notes.txt": "MODELRESPONSE\n",
        "docs/含 空格.txt": "example\n",
        "docs/long.txt": "".join(f"line {n}\n" for n in range(1, 501)),
        "ModelResponseFolder/unrelated.txt": "plain\n",
        "lang/alpha.kt": 'val s = "sample"\n',
        "lang/zeta.py": 's = "sample"\n',
        "lang/demo.c": 'const char *s = "sample";\n',
        "lang/demo.cpp": 'const char *s = "sample";\n',
        ".ignore": "ignored/\n",
        "ignored/out.txt": "ModelResponse\n",
        ".secret": "ModelResponse\n",
    }
    for name, contents in files.items():
        path = root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(contents, encoding="utf-8")


def make_scale(parent):
    root = parent / "scale"
    root.mkdir(exist_ok=True, parents=True)
    for n in range(161):
        (root / f"f{n:03}.txt").write_text("ModelResponse\n" * (12 + (n < 15)))


if __name__ == "__main__":
    parent = Path(sys.argv[1])
    make_small(parent)
    make_scale(parent)
