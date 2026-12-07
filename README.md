# NvimCode

NvimCode 把项目目录、当前源码和已打开的文件放进同一个 Neovim 三栏工作区。它面向在终端阅读和修改大型代码库的开发者。你可以按文件名打开源码、跨项目目录搜索文字、切回上次的阅读位置，也可以在断网的 Ubuntu 机器上继续使用这些功能。

## 离线部署

目标机器需要 **Neovim 0.11.5 或更高版本**及其 runtime，以及 `rg`。文件名搜索优先使用 `fd` 或 Ubuntu 的 `fdfind`，也支持回退到 `rg`。Release 随包提供可拖动的滚动条插件。安装只需当前用户的写权限。

在联网机器从 [GitHub Release](https://github.com/Tuzes/NvimCode/releases/latest) 下载 `NvimCode-v0.1.1-offline.tar.gz` 和对应的 `.sha256` 文件。将两者复制到离线机同一目录，在该目录运行：

```bash
sha256sum -c NvimCode-v0.1.1-offline.tar.gz.sha256 &&
  mkdir -p "$HOME/.local/opt" "$HOME/.local/bin" &&
  tar -xzf NvimCode-v0.1.1-offline.tar.gz -C "$HOME/.local/opt" &&
  ln -sfn "$HOME/.local/opt/NvimCode-v0.1.1/bin/NvimCode" "$HOME/.local/bin/NvimCode"
export PATH="$HOME/.local/bin:$PATH"
NvimCode "/path/to/project"
```

将最后一行的参数换成实际目录。不传参数会打开当前目录。要永久设置 PATH，将 export 行加入 `~/.bashrc`。已有同名启动器、Neovim 安装在自定义位置、配置系统剪贴板等情况，请参阅[离线安装与验收说明](docs/offline-ubuntu.md)。

## 使用方法

打开项目后，左栏浏览目录，中栏编辑，右栏切换已打开的文件。例如，按 Ctrl+P 输入文件名片段，第一次回车执行搜索，使用 ↑ / ↓ 将 `>` 移到想打开的相对路径，再按回车。相同文件名可通过目录区分。

| 操作 | 快捷键或命令 |
| --- | --- |
| 查找当前缓冲区，含未保存文字 | Ctrl+F，↑/↓ 切换，Enter 确认，Esc 恢复位置 |
| 搜索磁盘上的工作区文件 | 输入 `:find` 并回车，或使用 `:NvimCodeGrep`，输入后按 Enter 操作分组结果 |
| 终端无法区分 Ctrl+Shift+F | 普通模式按 `<leader>F` |
| 按名字打开文件 | Ctrl+P 输入文件名，Enter 开始搜索，↑/↓ 选择，再按 Enter 打开，Esc 取消 |
| 显示目录树或已打开文件 | `:NvimCodeTree`、`:NvimCodeFiles` |
| 定位已打开文件 | 单击右侧文件，中栏恢复视图，左树展开定位 |
| 复制绝对路径 | 在左侧目录或文件上双击左键，在树内也可按 y |
| 关闭文件 | 双击右侧文件，草稿保留，重新打开可继续编辑 |
| 保存 | Ctrl+S 保存当前文件，`:save` 保存全部修改 |
| 退出 | `:qqq` 退出并保留草稿，`:qqq!` 或 `:!qqq!` 放弃未保存修改退出，`:wqqq` 全部保存成功后退出 |

工作区历史保存在 `~/.nvimcode/`，保留最近访问的 30 个目录。重开时恢复文件、上次阅读位置、展开的目录及未写入源文件的草稿。右栏用红色文件名和星号标记修改，三栏内容溢出时各自显示单字符宽的滚动条。

## 配置

独立启动器会加载 `~/.config/nvimcode/init.lua`（设置 XDG_CONFIG_HOME 时使用其下的 nvimcode 目录）。默认从 PATH 查找工具，也可在配置中指定可执行文件和快捷键。

```lua
require('nvimcode').setup({
  tools = { rg = '/opt/bin/rg', fd = '/opt/bin/fd' },
  keys = { find = '<C-f>', grep = '<C-S-f>', files = '<C-p>', grep_fallback = '<leader>F' },
})
```

剪贴板不可用时运行 `:checkhealth vim.provider`。Linux 图形环境可使用 wl-clipboard 或 xclip。查看 [实施计划](IMPLEMENTATION_PLAN.md) 和 [实机验收步骤](tests/manual.md) 了解验收条件。测试可设置 `NVIMCODE_NVIM`、`NVIMCODE_FD`、`NVIMCODE_SCROLLVIEW` 分别指定程序或滚动条插件目录。

## 源码部署与构建

项目由 Lua 和 shell 脚本组成，Neovim 直接加载源码，无需编译器。若希望在现有 Neovim 配置中使用，可以安装为原生插件：

```bash
git clone https://github.com/Tuzes/NvimCode.git "${XDG_DATA_HOME:-$HOME/.local/share}/nvim/site/pack/plugins/start/NvimCode"
```

重启普通 nvim，执行 `:NvimCode /path/to/project`。用 `:NvimCodeClose` 关闭工作区。源码安装若需拖动滚动条，可将 [nvim-scrollview v6.3.0](https://github.com/dstein64/nvim-scrollview/tree/v6.3.0) 安装到同一 pack 目录的 `opt/nvim-scrollview`。

维护者可在 Linux 上使用 Bash、curl、GNU tar、gzip 和 sha256sum 生成离线包。从仓库根目录运行：

```bash
bash scripts/package.sh v0.1.1
(cd dist && sha256sum -c NvimCode-v0.1.1-offline.tar.gz.sha256)
```

脚本获取固定版本的滚动条源码，校验 SHA-256，将运行文件、文档和两份许可证一起写入 `dist/`。已有 v6.3.0 的 GitHub 标签源码压缩包时，可将其路径作为打包脚本的第二个参数，实现断网构建。

## 运行验证

从项目根运行以下命令。完整自动化测试使用隔离的 Xvfb、xterm、xdotool、ImageMagick import 和 xclip。实机验收使用执行命令的交互终端。

```bash
# 将路径换成解压后的 Release 中的滚动条目录
export NVIMCODE_SCROLLVIEW="$HOME/.local/opt/NvimCode-v0.1.1/vendor/nvim-scrollview"
export QA_DIR="$PWD/artifacts/qa/$(date -u +%Y%m%dT%H%M%SZ)"
bash tests/run.sh all --profile full --out "$QA_DIR"
bash tests/run.sh all --profile fallback --out "$QA_DIR"
# 可选，使用物理键鼠复验
# bash tests/run.sh manual --profile full --out "$QA_DIR"
bash tests/run.sh verify --out "$QA_DIR"
```

## 许可证

NvimCode 使用 [MIT 许可证](LICENSE)。发行包中的 nvim-scrollview 保留上游 MIT 许可证，见包内 `vendor/nvim-scrollview/LICENSE`。
