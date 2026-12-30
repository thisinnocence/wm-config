# Ubuntu 用户级中文字体

本机使用英文桌面。目标是让常用应用在显示中文时优先使用微软雅黑，同时保留原有西文字体。
配置只影响当前用户，无需 sudo。

## 安装和启用

先按 [桌面配置](desktop.md#display-和字体) 安装 Noto CJK 和 JetBrains Mono。
本机另外安装了微软雅黑（Microsoft YaHei）。将 `msyh.ttc`、`msyhbd.ttc` 和 `msyhl.ttc`
放入 `~/.local/share/fonts/microsoft-yahei/` 后，刷新缓存并确认常规字重匹配到 `msyh.ttc`：

```bash
fc-cache -f ~/.local/share/fonts/microsoft-yahei
fc-match 'Microsoft YaHei'
```

从仓库根目录安装 [Fontconfig 规则](20-chinese-font.conf)。已有同名文件时先比较内容并备份。

```bash
mkdir -p ~/.config/fontconfig/conf.d
cp -i docs/ubuntu/20-chinese-font.conf ~/.config/fontconfig/conf.d/
```

文件名前缀 `20` 遵循 Fontconfig 约定。Fontconfig 只会自动加载以数字开头、以 `.conf` 结尾的文件，
并按文件名排序，因此系统配置用 `10` 表示 hinting、`20` 表示 unhint、`30` 及以后表示 alias。
本仓库沿用该习惯：`10-chrome-font.conf` 专用于 Chrome，`20-chinese-font.conf` 用于通用中文规则，
两者在用户 `conf.d` 目录内按顺序加载。用户级 `conf.d` 由系统 `50-user.conf` 整块引入，
所以这里的 `20` 只决定用户目录内文件的相对顺序，不会排在系统 `30`、`45`、`69` 等规则之前。

重新启动相关应用。若 GNOME Shell 仍使用旧字体，保存工作后注销并重新登录。

## 字体选择

| 场景 | 英文 | 中文优先顺序 |
| --- | --- | --- |
| GNOME 界面 | Ubuntu Sans | Microsoft YaHei → Noto Sans CJK SC |
| 通用无衬线、衬线字体 | Noto Sans、Noto Serif | Microsoft YaHei → Noto Sans CJK SC |
| 通用等宽字体 | DejaVu Sans Mono | Microsoft YaHei → Noto Sans CJK SC |
| VS Code 编辑器和集成终端 | JetBrains Mono | Microsoft YaHei → Noto Sans Mono CJK SC |
| VS Code Markdown 预览 | Ubuntu Sans | Microsoft YaHei → Noto Sans CJK SC |

在 `~/.config/Code/User/settings.json` 中合并以下三项，保留其他设置。详见 [VS Code 配置](../dev/vscode.md)。

```json
{
  "editor.fontFamily": "'JetBrains Mono', 'Microsoft YaHei', 'Noto Sans Mono CJK SC', monospace",
  "terminal.integrated.fontFamily": "'JetBrains Mono', 'Microsoft YaHei', 'Noto Sans Mono CJK SC', monospace",
  "markdown.preview.fontFamily": "'Ubuntu Sans', 'Microsoft YaHei', 'Noto Sans CJK SC', sans-serif"
}
```

以下应用保留独立设置，详见桌面配置。

- [Chrome](desktop.md#google-chrome-字体) 使用 `10-chrome-font.conf`，也会影响部分英文。
- [Ghostty](desktop.md#ghostty) 通过 `font-codepoint-map` 指定汉字、标点和全角字符。
- [Kimpanel](desktop.md#中文输入法) 候选框使用 Microsoft YaHei 12。

## 验证与限制

```bash
fc-conflist | grep 20-chinese-font.conf
fc-match 'sans-serif:lang=zh-cn:charset=4e2d'
fc-match 'Ubuntu Sans'
fc-match 'JetBrains Mono'
```

第二条检查“中”字，应匹配 `msyh.ttc`。后两条应保留 Ubuntu Sans 和 JetBrains Mono。
在编辑器和终端输入 `ABC 中文测试。😀`，检查标点、行高和光标对齐。
微软雅黑是比例字体，若终端出现错位，可把 Noto Sans Mono CJK SC 调回微软雅黑之前。

规则调整字体候选顺序，无法按字符准确区分中日共用汉字。规则排除明确标为日文或韩文的请求，
但应用可能未传递语言信息。网页自带字体、PDF 嵌入字体和应用显式指定的字体可能优先。

## 恢复

将 `20-chinese-font.conf` 移出 `~/.config/fontconfig/conf.d/`，从备份恢复 VS Code 的三项设置，
再重启应用。保留 Chrome、Ghostty 和 Kimpanel 各自的配置。
