# 在离线 Ubuntu 使用 NvimCode

## 1. 确认离线机的环境

在目标机器运行以下命令。请确认 Neovim 至少为 **0.11.5**，并且安装了它对应的 runtime（语法高亮使用其中的文件）。Ubuntu 上 fd 的命令名也可能是 fdfind，两者都支持。缺少 fd 时，文件名搜索会回退到 rg。

```bash
nvim --version | head -1
rg --version | head -1
command -v fd || command -v fdfind
```

Release 内有启动器、Lua 插件以及 nvim-scrollview v6.3.0 和它的 MIT 许可证。包里没有架构相关的二进制，可用于已具备上述环境的 Ubuntu。系统剪贴板是可选功能，X11 会话可使用 xclip，Wayland 可使用 wl-copy 和 wl-paste。纯终端机器仍可编辑和搜索文件。

## 2. 下载、传输和安装

在联网机器打开 [v0.1.1 Release](https://github.com/Tuzes/NvimCode/releases/tag/v0.1.1)，下载附件 `NvimCode-v0.1.1-offline.tar.gz` 和同名的 `.sha256` 文件。GitHub 自动生成的 Source code 压缩包不含滚动条依赖。用 U 盘或内网传到离线机的同一目录，在该目录执行以下命令。

```bash
sha256sum -c NvimCode-v0.1.1-offline.tar.gz.sha256 &&
  mkdir -p "$HOME/.local/opt" "$HOME/.local/bin" &&
  tar -xzf NvimCode-v0.1.1-offline.tar.gz -C "$HOME/.local/opt" &&
  ln -sfn "$HOME/.local/opt/NvimCode-v0.1.1/bin/NvimCode" "$HOME/.local/bin/NvimCode"
export PATH="$HOME/.local/bin:$PATH"
command -v NvimCode
NvimCode --help
```

校验应显示 OK。若链接提示 File exists，用 `ls -l ~/.local/bin/NvimCode` 检查旧入口，先备份旧文件再建立新链接。要让新 Bash 终端也能找到命令，可将上面的 export 行添加到 `~/.bashrc`。保留解压目录，启动器通过符号链接定位插件。也可以直接运行解压目录下的 `bin/NvimCode`。

## 3. 启动和配置

从任意目录运行 `NvimCode "/path/to/project"`，把参数换成已有项目的路径。省略参数会打开当前目录。启动器默认使用 PATH 中的 nvim，若系统有多个版本，可执行 `NVIMCODE_NVIM=/opt/nvim/bin/nvim NvimCode .`。

启动器使用独立的 Neovim 配置名 nvimcode。默认按 PATH 查找 rg、fd 或 fdfind。若要指定路径或快捷键，在 `${XDG_CONFIG_HOME:-$HOME/.config}/nvimcode/init.lua` 中写入以下配置，路径换成目标机器的实际位置。

```lua
require('nvimcode').setup({
  tools = { rg = '/usr/bin/rg', fd = '/usr/bin/fdfind' },
  keys = { files = '<C-p>', find = '<C-f>', grep_fallback = '<leader>F' },
})
```

## 4. 离线验收

1. 将终端调至至少 104 列（较窄时会自动收起侧栏），打开一个含源码的项目，确认左栏显示目录树，中栏为编辑区，右栏为打开的文件。
2. 按 Ctrl+P 输入一个已有文件的部分名称，按 Enter 搜索。用方向键移动 `>` 标记，再按 Enter 打开文件。右栏应出现该文件。
3. 普通模式输入 `:find` 并回车，输入项目里确实存在的文字，检查命中分组并打开一条结果。
4. 打开超过一屏的文件，用鼠标拖动滚动条。运行 `:echo exists(':ScrollViewRefresh')` 应显示 2。
5. 使用 `:qqq` 退出，再次打开同一项目，确认打开的文件和阅读位置得到恢复。

历史和未保存草稿位于 `~/.nvimcode/`。卸载时移除启动器链接和对应的解压目录即可，历史目录可单独备份。
