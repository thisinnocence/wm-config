# Proxy 配置

这是可选配置。当前本机使用 Clash Verge Rev，监听 `127.0.0.1:7897`，支持 HTTP、HTTPS 和 SOCKS5。

## Shell proxy

部分终端 app 会自动继承 proxy variables；也可以在 shell 里显式维护开关函数。

下面配置可以加入 `~/.zshrc`。当前本机 `~/.zshrc` 定义这两个函数，并在文件末尾调用
`proxy`，所以每个新 shell 默认启用代理；需要临时关闭时执行 `unproxy`。
因此需要保持 Clash Verge 运行（监听 `127.0.0.1:7897`），否则新 shell 里的 CLI 可能卡在代理上。

```bash
proxy() {
  export HTTP_PROXY="http://127.0.0.1:7897"
  export HTTPS_PROXY="http://127.0.0.1:7897"
  export ALL_PROXY="socks5://127.0.0.1:7897"
  export http_proxy="$HTTP_PROXY"
  export https_proxy="$HTTPS_PROXY"
  export all_proxy="$ALL_PROXY"
  export NO_PROXY="localhost,127.0.0.1,192.168.0.0/16,10.0.0.0/8,172.16.0.0/12,::1"
  export no_proxy="$NO_PROXY"
}

unproxy() {
  unset HTTP_PROXY HTTPS_PROXY ALL_PROXY
  unset http_proxy https_proxy all_proxy
  unset NO_PROXY no_proxy
  echo "Proxy disabled"
}
```

说明：

- `curl`、Git HTTPS 等 CLI 会读取这些环境变量
- 长期运行的后台进程（如 Codex app-server daemon）只在启动时继承环境变量，需在开启代理的 shell 里重启；
  见 [nodejs.md](../dev/nodejs.md) 的 Codex app-server daemon 排障
- SSH 不会读取这些变量，GitHub SSH 需要单独配置
- apt 当前不配置 proxy，直接使用 mirror

### 附：WSL autoProxy 和 ALL_PROXY（非本机物理 Ubuntu）

以下仅适用于 WSL，不适用于本机物理 Ubuntu。如果 Windows 的 `.wslconfig` 开启了
`autoProxy=true`，WSL 通常会自动继承 Windows 系统代理，并生成：

```bash
HTTP_PROXY=http://127.0.0.1:7897
HTTPS_PROXY=http://127.0.0.1:7897
http_proxy=http://127.0.0.1:7897
https_proxy=http://127.0.0.1:7897
```

但 `ALL_PROXY` / `all_proxy` 一般不会自动生成，因为它不是 Windows 系统代理模型里的标准字段，而是 Unix CLI 生态里常用的“所有协议默认代理”变量。

上面的 `proxy()` 函数会手动补齐：

```bash
export ALL_PROXY="socks5://127.0.0.1:7897"
export all_proxy="$ALL_PROXY"
```

这样更多支持 SOCKS5 或 `ALL_PROXY` 的 CLI 工具会默认走 Clash Verge。保留 `NO_PROXY` / `no_proxy` 可以让本地和局域网地址绕过代理。

## 固定 Clash Verge 启动窗口大小（可选）

本机在 GNOME Wayland 下将主窗口设为 **1842 × 1251 逻辑像素**。Clash Verge Rev 2.6.0
即使已保存目标尺寸，首次显示时仍可能使用默认的 940 × 700，因此需要同时配置两项：

- [clash-verge-window.service](clash-verge-window.service) 在图形会话中运行
  [窗口监听脚本](clash-verge-window.py)，通过 AT-SPI 在主窗口创建时临时设置 GTK 最小尺寸，
  750 毫秒后解除限制，之后仍可手动缩小。需要 `python3-gi` 和 `gir1.2-atspi-2.0`。
- [clash-verge-size.path](clash-verge-size.path) 监视 `window_state.json`，
  由 [clash-verge-size.service](clash-verge-size.service) 写入应用恢复窗口时使用的尺寸，
  并关闭最大化和全屏。本机 GTK 缩放倍数为 2，文件中的宽高为 3684 × 2502。

从仓库根目录执行（可在首次启动前配置；已安装旧版的也需执行）：

```bash
state="$HOME/.config/io.github.clash-verge-rev.clash-verge-rev/window_state.json"
install -Dm644 docs/ubuntu/clash-verge-window.py ~/.local/lib/clash-verge-window.py
install -Dm644 -t ~/.config/systemd/user docs/ubuntu/clash-verge-{size.path,size.service,window.service}
systemctl --user daemon-reload
if [[ -f "$state" ]]; then
  cp --no-clobber "$state" "$state.before-size"
  systemctl --user start clash-verge-size.service
fi
systemctl --user enable --now clash-verge-size.path clash-verge-window.service
systemctl --user is-active clash-verge-size.path clash-verge-window.service
```

已打开的窗口不会被强制调整。要验证首次启动尺寸，请从托盘完全退出 Clash Verge 后再启动；
仅隐藏再显示同一个窗口不会重新应用尺寸。其他机器请按屏幕大小调整脚本中的逻辑宽高，
并将 `clash-verge-size.service` 的宽高设为逻辑值乘以 GTK 缩放倍数。

要恢复由应用记住窗口大小，执行：

```bash
systemctl --user disable --now clash-verge-size.path clash-verge-window.service
```

如果安装时已有状态文件，可退出 Clash Verge 后恢复最初备份：

```bash
state="$HOME/.config/io.github.clash-verge-rev.clash-verge-rev/window_state.json"
cp "$state.before-size" "$state"
```

## GitHub SSH proxy

安装 OpenBSD netcat：

```bash
# netcat-openbsd 提供 nc 命令，SSH ProxyCommand 用它连接 Clash Verge 的 SOCKS5 proxy
sudo apt install netcat-openbsd
```

编辑 `~/.ssh/config`：

```sshconfig
Host github.com
  HostName github.com
  User git
  Port 22
  IdentityFile ~/.ssh/id_ed25519
  IdentitiesOnly yes
  ProxyCommand nc -x 127.0.0.1:7897 -X 5 %h %p
```

验证：

```bash
ssh -T git@github.com
```

成功时会看到：

```text
Hi thisinnocence! You've successfully authenticated, but GitHub does not provide shell access.
```

## apt source

旧的 installer CD-ROM source 已禁用：

```text
/etc/apt/sources.list.d/cdrom.sources.disabled
```

安装器留下的空 `original.list` 和 `ubuntu.sources.curtin.orig` 已清理；当前目录只保留
生效的 `ubuntu.sources`、`vscode.sources`、`google-chrome.sources` 和上面的禁用文件。

当前 Ubuntu source 和 security source 都使用 SJTU mirror：

```text
URIs: https://ftp.sjtu.edu.cn/ubuntu/
Suites: resolute resolute-updates resolute-backports

URIs: https://ftp.sjtu.edu.cn/ubuntu/
Suites: resolute-security
```

之前使用 Aliyun mirror 时，curl 通过 HTTP/2 下载可达 8–14MB/s，但 APT 使用 HTTP/1.1，
被限速到约 40KB/s。SJTU mirror 在 HTTP/1.1 下实测 9–15MB/s，APT 下载 620 大包约
13.6MB/s。APT 仍通过 `/usr/share/keyrings/ubuntu-archive-keyring.gpg` 校验包签名。

检查 apt 没有 proxy：

```bash
apt-config dump | rg -i 'Acquire::.*Proxy|proxy'
```
