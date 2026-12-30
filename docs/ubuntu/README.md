# Ubuntu 双系统配置

本目录记录这台机器的 `Windows + Ubuntu 26.04.1 LTS` 双系统配置。目标是能快速恢复当前状态。

当前目标状态：

- UEFI 先进入 `ubuntu` shim/GRUB
- GRUB 显示 5 秒菜单
- 不手动选择时默认进入 Windows
- 需要时在 GRUB 菜单手动选择 Ubuntu
- Ubuntu 下隐藏 Windows NTFS 分区，避免误挂载和误写入

配置顺序：

1. [boot.md](boot.md): 配置 UEFI / GRUB 启动顺序
2. [driver.md](driver.md): 检查 NVIDIA 和 Wi-Fi driver
3. [ssd.md](ssd.md): 隐藏 Windows 分区，必要时只读挂载
4. [desktop.md](desktop.md): 配置桌面、[中文字体](font.md)、输入法、Dock、终端和 [DSH 启动窗口大小](desktop.md#dsh-启动窗口大小)
5. [proxy.md](proxy.md): 可选，配置 Clash Verge proxy 和启动窗口大小、GitHub SSH proxy、apt source

## 当前机器已应用的优化

- 根分区 ext4 使用 `noatime`，`fstrim.timer` 保持启用
- NetworkManager 关闭 Wi-Fi power save，降低 `rtw89` 电源管理相关异常
- GRUB 内核参数加入 `kho=off`，避免 KHO scratch 预留占用 GPU/pinned memory
- 屏蔽 GNOME 冗余的 IBus user service，`org.freedesktop.IBus` 由 Fcitx5 提供
- Ubuntu 与 security APT source 使用 SJTU mirror，避免 Aliyun 在 APT HTTP/1.1 下载下限速
- NVIDIA 驱动已升级到 `620.85.02`，使用 HWE 预编译模块
- APT 缓存已清理，`/etc/apt/sources.list.d` 只保留生效的源和 `cdrom.sources.disabled`
- `~/.pam_environment` 的 `XMODIFIERS` 使用 `\@im=fcitx`，避免 PAM 展开错误
- `~/.zshrc` 的 `ALL_PROXY` 使用 `socks5://`，代理由 `proxy` / `unproxy` 手动开关

检查：

```bash
findmnt -no OPTIONS /
systemctl is-enabled fstrim.timer
iw dev wlp4s0 get power_save
```

快速检查：

```bash
lsb_release -a
findmnt -no SOURCE,UUID,FSTYPE,TARGET /boot/efi
sudo efibootmgr -v
```
