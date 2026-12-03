# NvimCode 三栏工作区插件实施与验收计划

## 整体目标

用户可以在 Neovim 左侧目录树打开代码，在中栏编辑，通过右侧已打开文件清单切换。切回文件时，中栏恢复阅读位置，左树同步定位到该文件。三组快捷键分别用于查找当前文件中的文字、整个工作区中的文字、文件名。鼠标支持打开结果、拖动滚动条和复制文件绝对路径。[功能清单](list.txt)

采用 **Neovim Lua 插件**。中栏使用真实编辑缓冲区，可以沿用用户的保存、撤销、语法高亮及 LSP 插件。工作区搜索使用 ripgrep，文件名搜索优先使用 fd，滚动条集成现有插件。符号定义和引用跳转由现有代码导航插件负责。首个可复现的验收环境选用 Linux TUI、Neovim 0.11.5。

### 按原清单追踪

| 清单项 | 用户应能完成的操作 | 实现任务 |
| --- | --- | --- |
| 1 · 三栏 | 左栏展开当前目录，中栏编辑，右栏按文件名字母序列出已打开文件，同名时显示父路径 | T02、T03 |
| 2 · 三组快捷键 | `Ctrl+F` 忽略大小写并用 ↑/↓ 切换，`Ctrl+Shift+F` 在工作区搜索并按文件展示，`Ctrl+P` 找文件名 | T06、T07、T08、T09、T10 |
| 3 · 滚动条（优先实现的增强项） | 在中栏右缘按住滑块拖动，代码视口随之移动 | T10 |
| 4 · 高亮 | Java、Python、C、C++、Kotlin 打开即有可辨认的语法高亮 | T05 |
| 5 · 浏览位置 | A → B → A 后恢复 A 的光标、首个可见行和适用的水平偏移 | T04 |
| 6 · 输入 | 插入模式按 Tab 准确插入四个空格，回车继承上一行的缩进 | T05 |
| 7 · 鼠标 | 左击目录、文件、搜索结果和右栏项目，中栏保留原生点击定位和拖选 | T03、T08、T09、T10 |
| 9 · 右栏联动左树 | 单击右栏文件后，展开左树祖先、滚动到并高亮本次切换的文件 | T04、T10 |
| 10 · 右击复制 | 右击左树文件或左栏搜索中的文件组头，向系统剪贴板复制该文件的绝对路径 | T11 |
| 注意事项 | `rg`、`fd` 支持配置可执行文件路径，搜索结果可跳到文字命中位置 | T01、T07、T08、T09 |

编号沿用 `list.txt`，其中第 7 项之后是第 9 项。截图 2 用于比对三栏职责和文件清单，截图 1 用于比对查询、命中总数、文件数、可折叠分组、组内计数和高亮片段。

## 技术依据与已验证的可行性

| 技术选择 | 上游资料与本次隔离验证 |
| --- | --- |
| 原生分窗、缓冲区和视图 | Neovim 提供分窗、窗口内执行、光标和 extmark API。`winsaveview()` / `winrestview()` 可保存窗口视图。在固定尺寸下，500 行样例切走再返回，光标和首行恢复为行 205、字节列 3、首行 200。[窗口和缓冲区 API](https://neovim.io/doc/user/api/) · [视图函数](https://neovim.io/doc/user/vimfn/#winsaveview()) |
| 后台搜索与定位 | `vim.system` 接受参数数组、工作目录、流式回调和取消信号。`rg --json` 提供命中行及各个子匹配的字节区间。实测 ripgrep 15.2.0 返回 4 条命中行记录，展开后是 3 个文件、5 次命中。含中文前缀的一行可以跳到零基字节列 23 和 37。[Neovim 0.11.5 Lua 接口](https://raw.githubusercontent.com/neovim/neovim/v0.11.5/runtime/doc/lua.txt) · [ripgrep JSON 格式](https://docs.rs/grep-printer/latest/grep_printer/struct.JSON.html) |
| 文件名搜索 | fd 可按文件类型、字面量和大小写筛选，并以 NUL 分隔路径。实测 fd 10.3.0 和 `rg --files --null` 加 basename 过滤都返回两份同名 Java 文件。两者默认会应用各自支持的忽略规则，公共验收夹具使用 `.ignore`。[fd 10.3.0 手册](https://raw.githubusercontent.com/sharkdp/fd/v10.3.0/doc/fd.1) · [ripgrep 使用指南](https://github.com/BurntSushi/ripgrep/blob/master/GUIDE.md) |
| 编辑和高亮 | Neovim 0.11.5 自带运行时在五个样例中分别给出 `javaString`、`pythonString`、`cCppString`、`cppString`、`ktString`。显式映射 Tab 后，在 `x` 后输入 Tab、Z 得到 `x    Z`。验收可离线运行。[编辑选项](https://raw.githubusercontent.com/neovim/neovim/v0.11.5/runtime/doc/options.txt) · [Kotlin 内置语法](https://raw.githubusercontent.com/neovim/neovim/v0.11.5/runtime/syntax/kotlin.vim) |
| 终端按键和拖动 | 伪终端分别发送普通 Ctrl+F 和带 Shift 的 CSI u 序列，Neovim 触发了两个独立映射。配合 nvim-scrollview v6.3.0，在 120×40 的伪终端拖动 500 行文件的滑块，首个可见行从 1 变为 230。真实终端的组合键转发和物理鼠标列入 T12。[Neovim 终端键盘协议](https://neovim.io/doc/user/tui/#tui-input) · [滚动条及鼠标配置](https://raw.githubusercontent.com/dstein64/nvim-scrollview/v6.3.0/doc/scrollview.txt) |
| 鼠标目标与复制 | `getmousepos()` 提供被点击的窗口和行。隔离的 Xvfb 会话中，编辑焦点在另一文件时向左树发送右键事件，通过 `+` 寄存器写入路径。独立的 xclip 进程逐字节读回了包含 `docs/含 空格.txt` 的绝对路径，中心焦点保持原值。[鼠标坐标](https://neovim.io/doc/user/vimfn/#getmousepos()) · [系统剪贴板提供者](https://neovim.io/doc/user/provider/#clipboard-tool) |

## 行为约定

- **工作区根** 运行 `:NvimCode [目录]`，默认取发出命令时的当前目录。每个根使用独立工作标签页。根目录、树、视图和搜索任务按工作区保存。用户随后执行 `:cd`，已打开工作区仍搜索原来的根。
- **文件身份** 编辑用 `bufnr`，树和跳转用绝对路径，界面另存相对路径和显示文字。右栏采用忽略大小写的 basename 字母序，重名时按相对路径排序，再按原路径稳定区分。显示路径可缩略，打开和复制始终使用节点存储的完整路径。
- **搜索范围** 两个文字搜索默认按单行字面量匹配，忽略大小写。当前文件搜索读取实时缓冲区，包含未保存的编辑。工作区搜索读取根目录下已保存文件，遵循 rg 的隐藏文件、忽略规则和二进制文件默认策略。选择结果时复核当前缓冲区内容。`Ctrl+P` 默认匹配文件名中的连续片段，并展示相对路径。
- **切换与复制** 从右栏切换时，左栏若在展示搜索结果，先切回目录树并保留原查询，再定位本次激活的文件。通过符号链接节点复制时使用该节点在树中的绝对路径，保留链接名。右击文件一次直接复制，焦点留在操作前的窗口。
- **配置入口** 使用 `require('nvimcode').setup({ tools = { rg = '/opt/bin/rg', fd = '/opt/bin/fd' } })` 自定义工具。省略路径时自动发现。键位字段为 `keys.find`、`keys.grep`、`keys.files` 和 `keys.grep_fallback`。完整配置采用可区分组合键的终端、系统剪贴板提供者和 nvim-scrollview v6.3.0。

## 复验夹具与证据约定

当前项目根为仓库顶层。编写计划时，已有需求文件为 `list.txt`。以下实现路径均相对此根，代码位置以**拟新增文件和函数、命令或用例名**为锚点。T01 建立测试入口和夹具，后续每步增加相应实现、测试及证据。

| 临时工作区数据 | 固定预期 |
| --- | --- |
| 根目录名为 `sample workspace`。`src/a/ModelResponse.java` 第 2 行为 `public class ModelResponse {`，第 3 行为 `    String s = "中文 ModelResponse modelresponse";`，行首恰有 4 个 ASCII 空格。`src/b/ModelResponse.java` 第 2 行为 `public class ModelResponse {}`。`docs/notes.txt` 第 1 行为 `MODELRESPONSE` | 搜索 `ModelResponse` 得 5 次、3 个文件，各组为 3、1、1。a 文件第 3 行的区间为 `[23,36)` 和 `[37,50)`。仅在目录名命中的 `ModelResponseFolder/unrelated.txt` 不出现在文件名结果中。 |
| `.ignore` 含 `ignored/`，`ignored/out.txt` 和隐藏文件 `.secret` 都含相同词。另建 `lang/alpha.kt`、`lang/zeta.py`、`lang/demo.c`、`lang/demo.cpp`、`docs/含 空格.txt`、500 行的 `docs/long.txt` | 小夹具的内容搜索仍为 5 次。可分别复验忽略策略、五种语言、路径原样复制、排序、滚动与视图恢复。 |
| 另建独立大夹具，161 个文件各含 12 行 `ModelResponse`，前 15 个文件各多 1 行 | `161 × 12 + 15 = 1947`。用来复现截图中的统计量和分组显示，无需 Android 源码。 |

测试统一由 `bash tests/run.sh <T编号或动作> --profile <full或fallback> --out "$QA_DIR"` 驱动。`QA_DIR` 指向项目内 `artifacts/qa/<本次运行编号>/`。各用例写入命令、输入、预期值、实测值和通过状态，断言失败返回非零。下文的证据路径是**实施阶段产物**。本次可行性探针结果已列在上表。

## 分步实施任务

### T01 建立插件入口与可复验环境

- **文件与代码位置** `plugin/nvimcode.lua` 的命令注册区，`lua/nvimcode/init.lua` 的 `setup(opts)`，`lua/nvimcode/config.lua` 的 `defaults`、`resolve(opts)`，`tests/minimal_init.lua` 的启动段，`tests/fixtures.py` 的 `make_small()`、`make_scale()`，`tests/run.sh` 的参数分发，`tests/runner.lua` 的 `main()`，`tests/cases/T01.lua` 的 `run(ctx)`。
- **实现方式** 注册 `:NvimCode [dir]`、`:NvimCodeClose` 和各功能命令，按需加载对应模块。在同一进程多次调用 setup 时合并默认值，验证选项类型。测试脚本建立隔离的 XDG 目录和夹具，以 `nvim --headless -n -i NONE -u tests/minimal_init.lua -c "luafile tests/runner.lua"` 启动。初始化文件显式加载本项目，运行器向指定用例传入工作区、配置和证据目录，捕获断言后以 `qa!` 或 `cquit 1` 结束测试进程。
- **依赖关系** 起点。基础设施使用 Bash、Python 3 标准库和 Neovim 0.11.5。T02 起使用工作区命令，T06、T08、T09 分别接入各自搜索命令。
- **验收标准** 重复加载后每个命令只注册一次。有效工具路径（含空格）原样保留，错误选项指出具体字段。两次生成夹具得到相同内容，小、大夹具彼此隔离。
- **成功 QA** 用空配置和自定义 `tools.rg` 各启动一次，核对生效配置与工具版本，再独立运行 `T01` 得到断言报告。
- **失败 QA** 传入 `tools.rg = {}`，断言提示字段类型且保留上次有效配置。传入未知用例编号，测试入口返回非零并列出可执行编号。
- **证据输出路径** `$QA_DIR/<profile>/T01/environment.json`、`$QA_DIR/<profile>/T01/bootstrap.json`。
- **Recommended task executor category** Neovim 插件基础设施开发。

### T02 建立工作区与三栏布局

- **文件与代码位置** `lua/nvimcode/workspace.lua` 的 `open(root)`、`close(tab)`，`lua/nvimcode/layout.lua` 的 `mount(ws)`、`resize(ws)`、`show_left(ws, mode)`，`tests/cases/T02.lua` 的 `run(ctx)`。
- **实现方式** 检查目录后创建专用标签页，中心保留原生编辑窗口，左右各建一个 unlisted、`buftype=nofile` 的 scratch 缓冲区。控件使用 `filetype=nvimcodepanel` 和独立的角色标记。记录左右中窗口 ID，侧栏切换视图时复用窗口。常规宽度左 28、右 26 列，另外计入两条分隔线，至少留 48 列给编辑器。空间不足先收右栏，再收左栏，变宽后还原。窄屏时 `:NvimCodeTree`、`:NvimCodeFiles` 可通过临时浮窗显示需要的侧栏。
- **依赖关系** T01。
- **验收标准** 120×40 时从左到右恰有三个普通工作窗口，中栏可编辑。重复打开同一根复用工作区，另一根的树与任务独立。关闭工作区释放控件、事件和定时器，已修改的真实缓冲区仍可访问。
- **成功 QA** 打开两套临时根，在第一套依次调整为 120、70、120 列。核对窗口顺序、中心 ID、宽度策略和恢复后的侧栏。
- **失败 QA** 对不存在的根执行打开命令，现有窗口不变。手动关闭侧栏再重新显示。退出含未保存修改的工作区，回到原文件检查文本仍在。
- **证据输出路径** `$QA_DIR/<profile>/T02/layout.json`、`$QA_DIR/<profile>/T02/lifecycle.json`。
- **Recommended task executor category** Neovim 窗口与界面开发。

### T03 打通目录树和已打开文件清单

- **文件与代码位置** `lua/nvimcode/tree.lua` 的 `expand(ws, path, done)`、`render(ws)`、`node_at(ws, row)`，`lua/nvimcode/documents.lua` 的 `open_target(ws, target)`、`list_open(ws)`、`render_open(ws)`，`tests/cases/T03.lua` 的 `run(ctx)`。
- **实现方式** 展开一层才用 `vim.uv.fs_scandir` 读取该目录，目录在前，同类按名字排序。把渲染行映射到节点和绝对路径，目录链接按祖先集合防止循环展开。初始化右栏时，从已加载且 `buflisted` 的普通文件中选取根内文件。用 `BufEnter`、`BufFilePost`、`BufModifiedSet`、`BufDelete` 和 `BufWipeout` 跟踪中栏新打开的文件、改名、修改及关闭。保留切到后台的文件，排除帮助、终端和面板。树、右栏和后续搜索都调用 `open_target`，在中心窗口安全隐藏旧缓冲区并复用或加载目标。
- **依赖关系** T02。
- **验收标准** 打开文件只更新中栏，同一缓冲区在右栏仅有一项。同名文件分行显示父路径，修改标记和当前项正确。右栏默认按约定排序，原生关闭文件后列表更新。
- **成功 QA** 依次打开 `zeta.py`、b 下的 Java、`alpha.kt`、a 下的 Java，右栏依次为 `alpha.kt`、a 下的 Java、b 下的 Java、`zeta.py`。从右栏回车激活 b，验证完整路径和中心窗口 ID。
- **失败 QA** 列出后删除一个未打开文件，再尝试打开，给出路径提示并保留原编辑文件和修改。在无权读取的子目录或循环链接上展开，其他树节点仍可用。
- **证据输出路径** `$QA_DIR/<profile>/T03/tree.json`、`$QA_DIR/<profile>/T03/open-files.json`。
- **Recommended task executor category** Neovim 文件与缓冲区开发。

### T04 切换时恢复阅读位置并在左树定位

- **文件与代码位置** `lua/nvimcode/view.lua` 的 `save(ws, buf)`、`restore(ws, buf)`，`lua/nvimcode/tree.lua` 的 `reveal(ws, abs_path, activation_id)`，`lua/nvimcode/documents.lua` 的 `activate_from_list(ws, buf)` 和 `open_target` 的切换完成点，`tests/cases/T04.lua` 的 `run(ctx)`。
- **实现方式** 在统一切换入口及中栏的 `BufWinLeave` 事件中，用 `nvim_win_call` 和 `winsaveview()` 按工作区、bufnr 保存。进入目标后用 `winrestview()` 恢复，内容缩短时把行和字节列夹到有效边界。带显式命中坐标的搜索跳转优先落到命中。右栏激活成功后取目标完整路径，把左栏换回树，逐级展开从根到父目录的祖先。每层读取完成再找下一层，按节点定位行、滚入视口并用高亮标出，键盘焦点归中栏。窄屏用 T02 的临时侧栏展示该节点。快速切换以递增的激活序号淘汰过期回调。
- **依赖关系** T02、T03。T10 将物理单击接到与回车相同的激活函数。
- **验收标准** 固定尺寸下 A → B → A 恢复行、列、首个可见行及关闭折行时的水平偏移。右栏选择哪个文件，左树最终可见并选中的就是哪个完整路径。进入树前若在查看搜索结果，再次进入搜索可取回查询。
- **成功 QA** 把 `long.txt` 定位至行 205、零基列 3、首行 200，切走再返回核对三值。另用 300 列长行关闭折行，切换前后比较 `leftcol`。在左树折叠 `src` 后，从右栏先选 b 再选 a，核对同名节点的绝对路径、可见范围、中栏焦点。从左栏搜索模式重复一次。
- **失败 QA** 人为延迟 b 的目录读取，快速选择 b → a，延迟完成后仍选中 a。切到根外文件或祖先目录已被移走时，保留中心切换、清除过时选中项并提示路径状态。在 A 后台缩短其内容，再恢复到最近的有效位置，避免越界或跳回旧文件。
- **证据输出路径** `$QA_DIR/<profile>/T04/views.json`、`$QA_DIR/<profile>/T04/reveal.json`（含请求路径、选中路径、视口与焦点）。
- **Recommended task executor category** Neovim 窗口状态与交互开发。

### T05 落实输入规则和五种语言高亮

- **文件与代码位置** `lua/nvimcode/editing.lua` 的 `attach(buf)`、`apply_indent(buf)`、`detach(buf)`，`tests/cases/T05.lua` 的 `run(ctx)`。
- **实现方式** 在受管编辑缓冲区的文件类型及 indent 脚本加载后设置局部 `expandtab`、`tabstop=4`、`shiftwidth=4`、`softtabstop=4`、`autoindent` 和 `copyindent`。插入模式将 `<Tab>` 映射为四个 `<Space>`，确保在非对齐列也插入四个。清除冲突的 `indentexpr`、`cindent`、`smartindent`。默认回车继承上一行缩进。使用运行时 filetype 和 syntax，高亮兼容已启用的 Tree-sitter。记录插件接管的局部选项和映射供解除时恢复。
- **依赖关系** T03。
- **验收标准** 行首、字母后和缩进中按 Tab 都增加 4 个 ASCII 空格。在已有四空格且以 `{` 或 `:` 结尾的代码行末回车再键入字符，新行仍为四空格前缀。五种语言各有正确 filetype 和有效语法组或 Tree-sitter 捕获。
- **成功 QA** 用真实插入键序列逐字节断言 `x<Tab>Z` 得到 `x    Z`。分别打开五种扩展名的文件，在已知字符串内部用 `synID()` 或 `vim.inspect_pos()` 记录实际高亮组。
- **失败 QA** 设置一个会额外缩进的文件类型规则再进入工作区，复验回车。关闭外部解析器后复验五种内置高亮。切入目录树或独立普通文件，检查四空格映射的作用范围。
- **证据输出路径** `$QA_DIR/<profile>/T05/indent-bytes.json`、`$QA_DIR/<profile>/T05/syntax.json`。
- **Recommended task executor category** Neovim 编辑行为与语法高亮开发。

### T06 实现当前文件查找与上下切换

- **文件与代码位置** `lua/nvimcode/ui/query.lua` 的 `open(opts)`、`close()`，`lua/nvimcode/search/buffer.lua` 的 `start(ws)`、`scan(buf, query)`、`step(direction)`，`plugin/nvimcode.lua` 的 `:NvimCodeFind` 入口，`tests/cases/T06.lua` 的 `run(ctx)`。
- **实现方式** 可复用的一行输入框接受文本变更、确认和取消回调。查找始终绑定发起时的中栏缓冲区。用 `\c\V` 加转义后的查询构造 Vim 字面量模式，按行用 `matchstrpos()` 收集所有不重叠的零基字节区间，单独高亮当前项。大文件分批扫描，查询版本或 buffer changedtick 改变时丢弃旧批次。输入框获得焦点时，↑/↓ 也能移动中栏光标并滚动到命中。
- **依赖关系** T02、T04。键盘入口由 T10 统一绑定。
- **验收标准** 由当前光标向后选取首个命中，显示当前序号和总数。↑/↓ 支持同一行内切换和首尾循环。Enter 保留选中位置，Esc 清除临时高亮并恢复查找前的视图。
- **成功 QA** 在 a 下的 Java 文件首行发起 `ModelResponse` 搜索，依次定位 `(2,13)`、`(3,23)`、`(3,37)`，再向下一次回到第一项。新增未保存的小写命中后重新查询，计数增加 1。
- **失败 QA** 搜索 `[.*]`、反斜杠、空串和不存在的词，核对按字面量匹配、清空状态及“无结果”提示。扫描途中关闭输入框或删除目标缓冲区，旧回调不能移动新窗口。
- **证据输出路径** `$QA_DIR/<profile>/T06/navigation.json`、`$QA_DIR/<profile>/T06/cancel.json`。
- **Recommended task executor category** Neovim 搜索交互开发。

### T07 接入 rg 和 fd 并管理异步任务

- **文件与代码位置** `lua/nvimcode/tools.lua` 的 `resolve(name, opts)`，`lua/nvimcode/search/process.lua` 的 `start(ws, channel, argv, delimiter, handlers)`、`cancel(ws, channel)`，`tests/cases/T07.lua` 的 `run(ctx)`。
- **实现方式** 优先校验配置的可执行文件，再按默认策略发现 `rg`、`fd` 或发行版名 `fdfind`。显式路径有误时报告该路径。文件名搜索可转用已验证的 rg。用参数数组调用 `vim.system`，设 `cwd=ws.root`、`text=false`。每个进程独立拼接字节块，按换行拆 JSON 或按 NUL 拆文件名。用 `vim.schedule` 分批提交 UI，读完最后一批再结算。新查询、换根或关闭时取消旧进程，退出码和 stdout/stderr 由同一代任务归属。
- **依赖关系** T01。可与 T02 至 T06 分开开发。
- **验收标准** 根路径和可执行文件路径含空格也可运行。查询作为独立参数传入。rg 的 0 表示完成且有匹配，1 表示无匹配，2 表示错误。用户取消单独记账。fd 的成功空输出解释为空列表。启动失败、部分结果伴随错误均有可区分状态。
- **成功 QA** 将一条 JSON 记录拆在多字节字符中间，把两条 NUL 路径拆在任意位置，重组后逐字节相同。分别用默认路径和显式路径完成真实工具调用。
- **失败 QA** 模拟无权限的工具、找不到 rg、失效的 fd 配置和迟到的上一轮输出。仅相应能力降级，编辑器可继续工作。rg 已输出一组匹配后返回 2 时保留该组并标记结果不完整。
- **证据输出路径** `$QA_DIR/<profile>/T07/process.json`、`$QA_DIR/<profile>/T07/tool-errors.log`。
- **Recommended task executor category** Lua 异步进程与命令行工具集成开发。

### T08 实现工作区内容搜索与分组结果

- **文件与代码位置** `lua/nvimcode/search/workspace.lua` 的 `start(ws, query)`、`on_match(event)`、`jump(hit)`，`lua/nvimcode/ui/results.lua` 的 `render(ws)`、`toggle_group(path)`、`activate_row(row)`，`plugin/nvimcode.lua` 的 `:NvimCodeGrep`，`tests/cases/T08.lua` 的 `run(ctx)`。
- **实现方式** 左栏在树和搜索视图间切换，顶部保留查询和计数。输入防抖后在固定根执行 `rg --no-config --json --ignore-case --fixed-strings -- <词> .`。对 `event.type == "match"`，从 `event.data` 读取 `path`、`lines`、`line_number` 和 `submatches`。路径和行内容兼容 `text` 或 base64 编码的 `bytes`。每个子匹配保留原路径、1 基行和零基起止字节。按路径分组，组头显示文件名、父路径及次数，每个命中行项显示行号和带高亮的片段。裁剪预览时单独换算显示偏移，跳转沿用原始坐标。
- **依赖关系** T02、T03、T04、T06（输入框）、T07。
- **验收标准** 小夹具显示 5 次、3 个文件及 3/1/1 的组内计数。折叠不改变总数。大夹具完整统计 1947 次、161 个文件，首次最多绘制 200 个结果行，选择“显示更多”可逐批到达最后一项。统计覆盖全部返回结果。选择结果在中栏定位具体命中，左右栏保留。
- **成功 QA** 搜索大小写混合的 `ModelResponse`，折叠并展开 a 文件组。分别打开同一行的两个命中，断言光标为 `(3,23)` 和 `(3,37)`。搜索根内未打开的文件仍有结果。用大夹具核对界面计数和独立 rg 统计。
- **失败 QA** 快速输入两个不同词，较慢的旧结果不能覆盖新结果。无匹配显示零结果。文件已删除，或编辑缓冲区对应位置已变更时，提示该命中失效并可刷新，保留未保存文本。强制 rg 读取错误时显示部分结果状态。
- **证据输出路径** `$QA_DIR/<profile>/T08/groups.json`、`$QA_DIR/<profile>/T08/jumps.json`、`$QA_DIR/<profile>/T08/scale.json`。
- **Recommended task executor category** 搜索后端与 Neovim 结果界面开发。

### T09 实现按文件名打开

- **文件与代码位置** `lua/nvimcode/search/files.lua` 的 `find(ws, query)`、`accept(candidate)`，`lua/nvimcode/ui/picker.lua` 的 `render(candidates)`、`selected()`，`plugin/nvimcode.lua` 的 `:NvimCodeFindFile`，`tests/cases/T09.lua` 的 `run(ctx)`。
- **实现方式** 在根目录运行 `fd --type f --print0 --color never --ignore-case --fixed-strings -- <词> .`。fd 不可用时用 `rg --no-config --files --null -- .` 枚举，再按 basename 做忽略大小写的字面量子串筛选。两条路径均按相同规则排序、显示相对路径并保留原始路径。空查询列出候选，通过 ↑/↓、Enter 或单击打开，Esc 返回调用前的窗口。
- **依赖关系** T03、T04、T06（输入框）、T07。
- **验收标准** 输入 `modelresponse` 精确返回 a、b 下的两份 Java 文件。`ModelResponseFolder/unrelated.txt` 被排除。选中 b 后中栏和右栏标识均为 b 的文件。
- **成功 QA** 在有 fd 和仅有 rg 的环境各运行一次，比较公共夹具的候选、排序和选中路径。新增包含中文、空格或换行符的文件名，验证单个候选保持完整，控件以可读形式显示控制字符。
- **失败 QA** 测试以 `-` 开头的词、含正则元字符的词、空结果和选择前目标被删除。两种工具均不可用时提示配置 `tools.fd` 或 `tools.rg`，左侧目录树仍可手动打开文件。
- **证据输出路径** `$QA_DIR/<profile>/T09/candidates.json`、`$QA_DIR/<profile>/T09/opened.json`。
- **Recommended task executor category** Neovim 文件选择器与工具集成开发。

### T10 接通快捷键和鼠标并集成滚动条

- **文件与代码位置** `lua/nvimcode/input.lua` 的 `attach_keys(ws, buf)`、`dispatch_panel_click(ws, pos)`、`detach(ws)`，`lua/nvimcode/scrollbar.lua` 的 `attach(ws)`、`refresh(ws)`，`tests/tui_probe.py` 的 `send_keys()`、`click()`、`drag()`，`tests/cases/T10.lua` 的 `run(ctx)`。
- **实现方式** 在受管编辑区的普通和插入模式绑定 `<C-f>`、`<C-S-f>`、`<C-p>` 到 T06、T08、T09。提供 `<leader>F` 和 `:NvimCodeGrep` 作为工作区搜索备用入口，支持用户改键。记录接管前的 buffer-local 映射，在离开受管作用域时还原。在面板保留原生左键按下定位，抬起后用 `getmousepos()` 和行模型分派同一节点的单击，忽略拖选。树节点、右栏、结果组、命中或文件候选分别调用已有动作。中栏使用原生鼠标。启用鼠标时记录 `mouse` 原值，退出最后一个工作区时恢复插件管理的改动。
- **滚动条接入** 完整配置加载可选依赖 nvim-scrollview v6.3.0，采用右缘、文件溢出时显示、主鼠标键左键的配置。将 `nvimcodepanel` 合并到该插件的 `excluded_filetypes`，尊重用户已有的排除项。布局重排后调用 `:ScrollViewRefresh`。缺少依赖时报告滚动条未启用，普通滚轮和键盘滚动继续可用。
- **依赖关系** T02 至 T06、T08、T09。完整拖动测试需要已安装的 nvim-scrollview 和转发鼠标事件的终端。
- **验收标准** 可区分组合键的环境下，三组键各到自己的功能。传统终端仍可分别进入两种文字搜索。从中栏直接单击两侧面板一次即可激活正确项目，单击右栏同时通过 T04 的左树定位断言。拖动长文件滑块时首个可见行随拖动移动，松开后停止。中栏文本和修改标记保持原值。
- **成功 QA** 在伪终端发送普通 Ctrl+F、代表 Ctrl+Shift+F 的 CSI u 序列及 Ctrl+P，记录路由。用 SGR 鼠标依次点击目录、右栏同名文件、搜索片段，再拖动滑块到中部并向上拖回。记录拖动前、中、后首行。真实键鼠由 T12 再走一遍。
- **失败 QA** 让终端把两种 Ctrl+F 发送为相同序列，验证普通查找及备用工作区快捷键。用 `:lua print(vim.fn.keytrans(vim.fn.getcharstr()))` 实测两种按键并提示检查终端拦截。切到短文件、关闭滚动条依赖、在正文拖选或在空白行单击，均不得误触面板动作。
- **证据输出路径** `$QA_DIR/<profile>/T10/keys.json`、`$QA_DIR/<profile>/T10/clicks.json`、`$QA_DIR/<profile>/T10/drag.json`。
- **Recommended task executor category** 终端输入与 Neovim UI 集成开发。

### T11 右击左侧文件复制绝对路径

- **文件与代码位置** `lua/nvimcode/input.lua` 的 `handle_left_panel_right_click(key)`，`lua/nvimcode/tree.lua` 的 `node_at(ws, row)`，`lua/nvimcode/ui/results.lua` 的 `path_at_group(ws, row)`，`lua/nvimcode/clipboard.lua` 的 `copy_path(abs_path)`，`tests/cases/T11.lua` 的 `run(ctx)`，`tests/tui_probe.py` 的 `right_click()`。
- **实现方式** 在具名命名空间用 `vim.on_key` 观察 `<RightMouse>` 和 `<RightRelease>`。用鼠标实际的 winid、屏幕行和面板行模型识别树文件或搜索文件组头，排除末行以下的空白。按下时暂存对应的绝对路径并消费按键，在同一节点抬起时调度一次复制。拖出或节点已替换则取消。其他窗口的右键沿用 Neovim 原生处理。先用 `vim.fn.has('clipboard')` 检查提供者，再用 `vim.fn.setreg('+', abs_path, 'v')` 写入字符型系统寄存器，内容保留中文、空格、链接名，末尾无换行符。关闭最后一个工作区时卸载监听。
- **依赖关系** T03（节点路径）、T08（搜索文件组头）、T10（鼠标窗口路由）。系统集成验收需要可用的 Neovim clipboard provider。
- **验收标准** 中栏编辑 A、鼠标右击左树 B 时，在另一应用粘贴得到 B 的完整绝对路径，中栏内容、光标和焦点保持原值。普通目录、表头或空白区域不会复用上一个文件路径。
- **成功 QA** 展开两个同名 Java 文件，右击 b 节点，在搜索视图右击同一文件的组头，两次核对绝对路径。再右击 `docs/含 空格.txt`，在独立进程逐字节比较系统剪贴板与预期路径，可用 X11 的 `xclip -selection clipboard -o` 或图形应用粘贴。另用测试提供者记录寄存器类型和写入次数，断言每次只写一次。
- **失败 QA** 向测试剪贴板预置哨兵，右击目录或在按下后拖出，断言哨兵不变。缺少提供者、写入抛错或返回非零时，展示路径和 `:checkhealth vim.provider` 诊断入口，并记录复制失败。终端拦截右键时，树内提供 `y` 调用同一复制动作。
- **证据输出路径** `$QA_DIR/<profile>/T11/right-click.json`、`$QA_DIR/full/T11/clipboard-readback.txt`、`$QA_DIR/<profile>/T11/provider-error.json`。
- **Recommended task executor category** Neovim 鼠标与系统剪贴板集成开发。

### T12 执行端到端验收并交付操作说明

- **文件与代码位置** `tests/run.sh` 的 `all`、`manual`、`verify` 分支，`tests/verify.py` 的 `summarize(run_dir)` 和 `check_required_evidence(run_dir)`，`tests/manual.md` 的下列六组操作，`README.md` 的安装、启动、快捷键、工具路径、滚动条与剪贴板章节。
- **实现方式** `all` 按依赖运行 T01 至 T11 的自动断言。适合无界面验证的用例走 headless，终端输入、跨窗点击与拖动走固定尺寸的伪终端。`manual` 打开同一套夹具，提供证据目录并记录终端、窗口尺寸、工具版本和人工观察。`verify` 按原清单编号汇总两种配置的结果，为缺失证据、未运行、预期降级和实际失败分别保留状态。
- **依赖关系** T01 至 T11。完整配置需要能转发独立组合键、左右键和拖动的终端，以及可从另一程序粘贴的系统剪贴板。
- **验收标准** 按下节逐项判定基础通过或完整通过。报告中的每个结论都关联到具体用例、预期值和本次运行证据，两张参考图各有一张对应的实际界面截图。
- **成功 QA** 从新启动的 Neovim 走完“目录打开 → 编辑 → 查找 → 从右栏切换 → 左树定位 → 复制另一文件路径 → 拖动”。同一工作区内复用中心编辑窗口并保留未保存的编辑。以干净环境重跑可得到相同的搜索计数、文件身份和复制值。
- **失败 QA** 在验收副本中移走剪贴板读回文件或把同名文件目标改为错误路径，`verify` 必须指出 T11 或 T04 及缺失或不匹配的字段，返回非零。只有备用键测试通过、原组合键在支持环境尚未实按时，报告该项待验。
- **证据输出路径** `$QA_DIR/final/report.md`、`$QA_DIR/final/checks.json`，人工记录和截图存入 `$QA_DIR/<profile>/T12/`。
- **Recommended task executor category** 端到端 QA 与发布验收。

## 最终方案验收

用户确认 T12 可采用真实 xterm 的自动化键鼠操作替代物理操作。完整配置的 `all` 会启动 xterm，通过 X11 XTEST 执行下列六组验收并生成截图及 `full/T12/terminal.json`。使用此方式时可跳过 `manual` 命令，表中的人工记录由该终端记录替代。

### 执行顺序与命令

T01 后可以分别开展 T02 和 T07。文件操作主线为 T02 → T03 → T04 → T06，T05 在 T03 后可独立开展。T06、T07 完成后可分别开展 T08、T09，再接 T10 → T11 → T12。每步先运行自己的用例，再进入依赖它的步骤。

实现 T12 后，从项目根运行以下命令。`full` 使用真实 rg、fd、滚动条和系统剪贴板。`fallback` 保留 rg，隔离 fd、滚动条与剪贴板提供者，并模拟终端发送相同 Ctrl+F 编码。工具均缺失和 rg 错误由 T07、T09 的独立失败用例覆盖。

```bash
export QA_DIR="$PWD/artifacts/qa/$(date -u +%Y%m%dT%H%M%SZ)"
bash tests/run.sh all --profile full --out "$QA_DIR"
bash tests/run.sh all --profile fallback --out "$QA_DIR"
bash tests/run.sh manual --profile full --out "$QA_DIR"
bash tests/run.sh verify --out "$QA_DIR"
```

### 实机操作与通过条件

| 步骤 | 操作与可观察的结果 | 必留证据（相对本次 `$QA_DIR`） |
| --- | --- | --- |
| 1 · 布局与打开文件 | 在 120×40 或更宽的真实终端打开小夹具，从左树打开两个同名 Java 和一个 Python 文件。比对截图 2，中栏可编辑、右栏排序正确、同名项可区分。用鼠标在中栏点选和拖选文本。 | `full/T12/layout.png`、`full/T03/open-files.json` |
| 2 · 本地编辑与查找 | 查看五个语言样例的高亮。在非对齐列按 Tab，回车后检查缩进。打开 a 下的 Java，实按 Ctrl+F，用 ↑/↓ 越过同一行的两个命中。在未保存的改动中重复搜索。 | `full/T05/indent-bytes.json`、`full/T05/syntax.json`、`full/T06/navigation.json`、`full/T12/manual.json` |
| 3 · 两种工作区查询 | 实按 Ctrl+P，以小写词打开 b 下的 Java。实按 Ctrl+Shift+F，在小夹具取得 5 次/3 文件并点击具体片段。再在大夹具取得 1947 次/161 文件。比对截图 1 的文件组、次数、父路径、高亮与折叠。 | `full/T12/search.png`、`full/T08/scale.json`、`full/T09/candidates.json`、`full/T10/keys.json` |
| 4 · 右栏切换、左树跟随及位置恢复 | 切回小夹具，打开 `long.txt` 并记下光标行、列和首个可见行。折叠 `src`，切到左栏搜索视图，从右栏依次单击 a、b 两个同名项。每次检查中栏路径、左树选中节点和焦点。点回 `long.txt` 核对先前记录的三值。 | `full/T12/reveal.png`、`full/T04/reveal.json`、`full/T04/views.json` |
| 5 · 右击路径 | 中栏停留在 Java，右击左侧 `docs/含 空格.txt`，粘贴进另一程序并与夹具的完整绝对路径逐字节比对。复验点击目录不会把上一次文件误复制。 | `full/T11/clipboard-readback.txt`、`full/T11/right-click.json`、`full/T12/manual.json` |
| 6 · 拖动与降级 | 在 500 行文件中，用物理鼠标按住滑块向下再向上拖动，核对视口连续移动、松开后停住。检查降级配置下文件名查找使用 rg，备用键可进工作区搜索，剪贴板错误有可读反馈。 | `full/T12/scroll-before.png`、`full/T12/scroll-after.png`、`full/T10/drag.json`、`fallback/T09/candidates.json`、`fallback/T11/provider-error.json` |

**基础通过** 要求清单 1、2、4、5、6、7、9、10 和工具路径配置均通过，对应失败场景按预期处理。原始三组快捷键在能区分按键的终端实按成功，系统剪贴板有跨应用读回证据。**完整通过** 在此基础上要求第 3 项的真实拖动通过。如果只有优先增强项待验，报告写明“基础通过，滚动条待验”。任一必选项失败或缺少证据时，列出任务编号、重现步骤及复验命令。以完整交付为目标的 `verify` 仅在完整通过时返回 0。

**计划交付核对** 功能清单的九个编号、工具路径约定、两张截图的关键交互均已映射到任务。T01 至 T12 各自给出代码锚点、实现方式、依赖、验收标准、成功与失败 QA、证据路径及执行者类别。插件实施与产品验收从 T01 开始。
