# Ubuntu 桌面配置

OS: Ubuntu 26.04 LTS

## Power

功耗模式用 `Settings -> Power -> Power Mode` 调成 `Balanced`，避免风扇过于频繁拉高。

如果 `Win + L` 锁屏后无法唤醒，先关闭 Mutter experimental features，注销重登后测试：

```bash
gsettings set org.gnome.mutter experimental-features "[]"
gsettings get org.gnome.mutter experimental-features
```

## Display 和字体

显示设置用 `Settings -> Displays` 调整：

```text
Monitor: DP-3 PHL 27M2N5810
Resolution: 3840x2160 @ 160Hz
Scale: 125%
```

注：`Display Scale` 会整体放大窗口、按钮、图标和标题栏等 UI 元素。

安装字体：

```bash
# CJK = Chinese / Japanese / Korean，用于中文、日文、韩文字体 fallback
# Noto 是 Google 的开源字体家族，Noto CJK 覆盖中日韩字符
sudo apt install fonts-noto-cjk fonts-noto-cjk-extra fonts-jetbrains-mono
fc-cache -fv
```

微软雅黑安装、用户级中文回退和 VS Code 字体设置见 [中文字体](font.md)。

当前字体设置通过 `GNOME Tweaks -> Fonts` 调整：

```text
UI font: Ubuntu Sans 11
Document font: Sans 11
Monospace font: JetBrains Mono 11
Scaling Factor: 1.15
Hinting: Slight
Antialiasing: rgba
```

注： `Scaling Factor` 主要放大字体， 以及部分尺寸随字体变化的控件。

检查：

```bash
fc-match "Noto Sans CJK SC"
fc-match "JetBrains Mono"
gsettings get org.gnome.desktop.interface text-scaling-factor
```

## 中文输入法

安装 Fcitx5 + Pinyin：

```bash
sudo apt install -y fcitx5 fcitx5-chinese-addons fcitx5-config-qt fcitx5-frontend-all
im-config -n fcitx5
```

当前输入法环境变量来自 `~/.config/environment.d/im-fcitx5.conf`：

```bash
XMODIFIERS=@im=fcitx
QT_IM_MODULE=fcitx
QT_IM_MODULES=wayland;fcitx
```

`~/.pam_environment` 同时保留这些变量供 GDM/PAM 登录环境使用。PAM 会把 `@` 当作
PAM item 前缀，因此该文件里的 `XMODIFIERS` 必须写成：

```bash
XMODIFIERS	DEFAULT=\@im=fcitx
```

否则登录日志会出现
`pam_env(gdm-password:session): Expandable variables must be wrapped in {} <@im=fcitx>`
并忽略该变量。

检查：

```bash
cat ~/.xinputrc
systemctl --user show-environment | rg 'XMODIFIERS|QT_IM'
```

注销重登后打开 `Fcitx 5 Configuration`，添加 `Pinyin`。如果列表中看不到 Pinyin，取消 `Only Show Current Language` 后再搜索。

常见处理：

- GNOME Wayland 下候选框位置异常，可安装并启用 Kimpanel / Input Method Panel 类 GNOME extension
- 候选框字体由 Kimpanel 单独控制，在扩展设置中选择 `Microsoft YaHei 12`。可用以下命令核对：

  ```bash
  dconf read /org/gnome/shell/extensions/kimpanel/font
  ```

- 如果只看到汉字、看不到拼音预编辑串，在 `Fcitx 5 Configuration -> Global Options` 关闭 `Client Preedit`
- VS Code 全局搜索 `Ctrl+Shift+F` 如果被 Fcitx5 简繁转换占用，就在 Fcitx5 GUI 里修改或禁用该快捷键

Ubuntu 26.04 的 GNOME 会话默认仍会启动 `org.freedesktop.IBus.session.GNOME.service`。使用 Fcitx5 时，
Fcitx5 的 `ibusfrontend` 会占用 `org.freedesktop.IBus`，导致该服务报
`current session already has an ibus-daemon` 并进入 failed。本机已屏蔽这个冗余服务：

```bash
systemctl --user mask org.freedesktop.IBus.session.GNOME.service
systemctl --user stop org.freedesktop.IBus.session.GNOME.service
systemctl --user reset-failed
```

检查：

```bash
systemctl --user --failed
busctl --user list | rg 'org.freedesktop.IBus'
```

`org.freedesktop.IBus` 应归属于 `fcitx5`。如果以后改用 IBus，需要先执行
`systemctl --user unmask org.freedesktop.IBus.session.GNOME.service`。

重启 Fcitx5：

```bash
fcitx5 -r
```

## Ubuntu Dock

让点击 Dock 图标的行为更接近 macOS：单窗口时最小化，多窗口时显示预览。

```bash
gsettings set org.gnome.shell.extensions.dash-to-dock click-action minimize-or-previews
gsettings get org.gnome.shell.extensions.dash-to-dock click-action
```

恢复默认值：

```bash
gsettings reset org.gnome.shell.extensions.dash-to-dock click-action
```

## Flameshot

安装：

```bash
sudo apt install flameshot
```

在 `Settings -> Keyboard -> View and Customize Shortcuts -> Custom Shortcuts` 添加：

```text
Shortcut: F1
Command: flameshot gui
```

`Flameshot --pin` 在当前 GNOME Wayland 下兼容不好，不作为默认流程。

## Google Chrome 字体

本机通过 `~/.config/fontconfig/conf.d/10-chrome-font.conf` 为 `prgname=chrome` 设置字体替换。
Chrome 界面的 `Ubuntu Sans` 和网页常用的 `sans-serif`、`serif`、`Arial`、`Noto Sans CJK SC`
等字体都映射到 `Microsoft YaHei`。规则也会影响英文，不替换 `monospace`。

修改配置后完全退出并重新打开 Chrome。用以下命令模拟 Chrome 的字体请求，前两项应匹配到微软雅黑，
第三项应保留等宽字体：

```bash
fc-match 'Ubuntu Sans:prgname=chrome'
fc-match 'Noto Sans CJK SC:prgname=chrome'
fc-match 'monospace:prgname=chrome'
```

## Ghostty

本机使用 Ghostty 1.4.0。GNOME 文字缩放为 115% 时，Ghostty 1.3.1 计算输入法光标坐标时
多除了一次文字缩放系数，导致候选框越靠近终端底部偏移越明显。
[1.4.0 的 GTK 实现](https://github.com/ghostty-org/ghostty/blob/v1.4.0/src/apprt/gtk/class/surface.zig#L3239-L3263)
已修正坐标换算，可以保留桌面缩放和字体设置。

升级后，旧窗口仍运行旧版本。可用 `ghostty --gtk-single-instance=false` 启动独立进程，
在窗口顶部和底部分别输入拼音，检查候选框是否跟随光标。

配置文件：

```text
~/.config/ghostty/config.ghostty
```

当前配置：

```bash
# 窗口初始大小，单位是终端网格，不是像素
window-width = 180
window-height = 56

# Ubuntu 风格主题
theme = Ubuntu

# 光标用方块
cursor-style = block
cursor-style-blink = false

# Ghostty 的 shell integration 默认会在提示符处把光标改成 bar，覆盖 cursor-style
shell-integration-features = no-cursor

# 指定范围内的汉字、中文标点和全角字符使用微软雅黑，英文和数字沿用终端默认字体
font-codepoint-map = U+3000-U+303F,U+3400-U+4DBF,U+4E00-U+9FFF,U+F900-U+FAFF,U+FF01-U+FF60,U+FFE0-U+FFE6=Microsoft YaHei
```

用 `ghostty +show-config | rg font-codepoint-map` 检查加载后的六段映射。

注：如果希望光标在提示符处也保持块状，必须保留 `shell-integration-features = no-cursor`。
该项只关闭 shell integration 的 `cursor` 特性，其余默认特性（`title`、`path` 等）保持不变。
修改后按 `Ctrl+Shift+,` 重载配置，并新开一个终端窗口或标签页让 shell integration 生效。

## DSH 启动窗口大小

DeepSeek Harness 桌面版 `0.4.0-rc.2` 的初始窗口固定为 `1280 × 820`，没有对应的配置项。
在 GNOME 50 / Wayland 下使用[本地扩展](dsh-start-size@local/)将主窗口调整为 `1708 × 1159`
逻辑像素（不含阴影）。窗口显示时只调整一次，之后可以自由拖动缩放，不记忆新尺寸。
如果显示器工作区更小，扩展会按可用宽高限制窗口大小。

从仓库根目录安装到当前用户，不需要修改 AppImage：

```bash
src=docs/ubuntu/dsh-start-size@local
dest="$HOME/.local/share/gnome-shell/extensions/dsh-start-size@local"
install -Dm644 -t "$dest" "$src/metadata.json" "$src/extension.js"
```

首次安装后先注销并重新登录，让 GNOME 发现扩展，再执行：

```bash
gnome-extensions enable dsh-start-size@local
gnome-extensions info dsh-start-size@local
```

确认扩展已启用，完全退出并重新打开 DSH。要调整默认宽高，修改
[extension.js](dsh-start-size@local/extension.js) 中的 `1708` 和 `1159`，重新安装并注销重登。
升级 GNOME 大版本后需重新确认[版本兼容性](dsh-start-size@local/metadata.json)。

恢复 DSH 默认启动尺寸：

```bash
gnome-extensions disable dsh-start-size@local
```

## VS Code

VS Code 建议使用 Microsoft 官方 `.deb` / apt 源版本，不建议使用 snap 版。
