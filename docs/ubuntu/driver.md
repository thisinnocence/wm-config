# Ubuntu driver

本机是 Ubuntu 26.04 LTS，Desktop session 使用 Wayland。硬件重点是 NVIDIA GPU 和 Realtek Wi-Fi。

## NVIDIA

当前硬件和驱动：

```text
GPU: NVIDIA GeForce RTX 4060 Ti
Driver: 620.85.02
Installed package: nvidia-driver-620-open
HWE module package: linux-modules-nvidia-620-open-generic-hwe-26.04
```

当前已升级到 `620.85.02`，`ubuntu-drivers devices` 仍把 `nvidia-driver-620-open` 标为推荐。
升级驱动必须重启，
不要在图形会话里只升级用户态库而不重启，否则运行中的内核模块仍是旧版本。

检查推荐驱动：

```bash
ubuntu-drivers devices
```

安装推荐驱动和 HWE 预编译模块（避免 DKMS 编译）：

```bash
sudo apt install nvidia-driver-620-open linux-modules-nvidia-620-open-generic-hwe-26.04
reboot
```

重启后检查：

```bash
nvidia-smi
```

驱动包生成的 `/etc/modprobe.d/nvidia-graphics-drivers-kms.conf` 当前包含：

```text
options nvidia_drm modeset=1
options nvidia NVreg_PreserveVideoMemoryAllocations=1
options nvidia NVreg_TemporaryFilePath=/var
```

检查 suspend/resume 参数：

```bash
grep -E 'PreserveVideoMemoryAllocations|DynamicPowerManagement' /proc/driver/nvidia/params
```

## Display

显示器配置文件：

```text
~/.config/monitors.xml
```

当前显示配置：

```text
Connector: DP-3
Monitor: PHL 27M2N5810
Resolution: 3840x2160 @ 160Hz
Scale: 125%
```

日常调整直接用 `Settings -> Displays`，不要手写 `monitors.xml`。

## Wi-Fi

当前无线网卡：

```text
Hardware: Realtek RTL8852BE PCIe 802.11ax
Driver: rtw89_8852be
Kernel module: rtw89_8852be
```

本机曾出现 idle suspend 后 Wi-Fi 无法稳定唤醒，kernel log 有 `timed out to flush pci txch` / `timed out to flush queues`。
当前 workaround 是关闭 `rtw89_pci` 的部分 PCIe power-management：

```bash
sudo vim /etc/modprobe.d/rtw89-pci.conf
```

内容：

```text
options rtw89_pci disable_clkreq=Y disable_aspm_l1=Y
```

应用：

```bash
sudo update-initramfs -u
reboot
```

重启后检查，期望都输出 `Y`：

```bash
cat /sys/module/rtw89_pci/parameters/disable_clkreq
cat /sys/module/rtw89_pci/parameters/disable_aspm_l1
```

另外，本机已关闭 NetworkManager 的 Wi-Fi power save，减少 `rtw89` 在空闲/唤醒时的异常。
配置在 `/etc/NetworkManager/conf.d/wifi-powersave-off.conf`：

```text
[connection]
wifi.powersave = 2
```

应用并检查：

```bash
sudo systemctl restart NetworkManager
iw dev wlp4s0 get power_save   # 期望 Power save: off
```

需要恢复系统默认省电时删除该文件并重启 NetworkManager。

排查上一轮启动日志：

```bash
journalctl -b -1 -k --no-pager | rg -i 'rtw89|timed out to flush|read rf busy|read swsi busy'
journalctl -b -1 --no-pager | rg -i 'suspend|resume|gnome-shell|gdm|fprintd|power key'
```
