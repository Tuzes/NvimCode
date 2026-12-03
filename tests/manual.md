# NvimCode 实机验收

在项目根执行 `bash tests/run.sh manual --profile full --out "$QA_DIR"`。驱动程序显示夹具路径和截图目录，并在当前终端打开 Neovim。请使用物理键盘和鼠标完成以下操作。退出 Neovim 后，按实际观察为每组输入 pass、fail 或 pending。

1. 展开 src/a 和 src/b，打开两份 ModelResponse.java 和 lang/zeta.py。检查三栏及字母序，在中栏点击并拖选文字。保存 layout.png。
2. 分别打开 Java、Python、Kotlin、C、C++ 样例核对高亮。在字母后按 Tab，确认增加四个空格。在四空格缩进行尾回车并键入字符，确认继承四空格。实按 Ctrl+F 输入 ModelResponse，用上下箭头切换同一行的两处命中，然后验证未保存编辑可被找到。
3. 实按 Ctrl+P，输入词并回车搜索，再选择第二份同名文件。输入 :find 并回车 在小夹具查找 ModelResponse，核对 5 次、3 文件和可折叠结果。使用驱动程序打印的大夹具路径运行 :NvimCode，再次核对 1947 次、161 文件。保存 search.png。
4. 回到小夹具，在 long.txt 记下光标和可见首行。折叠 src，打开工作区搜索，再单击右栏两个 Java 文件，核对左树选中路径和中栏焦点。返回 long.txt 对照原位置。保存 reveal.png。
5. 中栏停留在 Java，双击左树 docs/含 空格.txt，粘贴到另一应用，核对绝对路径及编辑焦点。对目录重复操作，检查复制值为该目录绝对路径。
6. 打开 long.txt，保存 scroll-before.png。按住中栏右缘滑块向下拖并松开，保存 scroll-after.png，再向上拖回。检查松开时视口停止，正文可正常拖选。
