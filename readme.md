#### desktop
每台新机器装之前，把 `hosts/desktop.nix` 里的 `my.disk.device` 改成目标磁盘（`lsblk` 确认；U 盘可能是 `/dev/sda`，内置盘可能是 `/dev/sdb`）。
```shell
passwd root
systemctl start sshd
ip a
cd /home/vincent/nixos
nix run github:nix-community/nixos-anywhere -- \
  --build-on local \
  --generate-hardware-config nixos-facter hosts/desktop-facter.json \
  --flake "path:$PWD#desktop" \
  root@<IP>
```
- `--build-on local` 在 xps 上构建（能用本地代理），之后整个闭包推到目标机。
- `--generate-hardware-config nixos-facter` 让nixos-anywhere在目标机上自动生成硬件报告，写到 `hosts/desktop-facter.json`，不用手动复制。
- `path:$PWD` 让 flake 看到本地未提交的改动。
- 会清空 `my.disk.device` 指向的整块磁盘。
- 初始密码 `1234`，第一次登录后执行 `passwd` 改掉。
- 装完 openssh 已启用，可以直接 `ssh -i ~/.ssh/vps vincent@<IP>`（两台机器共用 `keys/authorized-keys.nix` 里的公钥，密码登录已禁用）。
- 只支持 UEFI；Legacy BIOS 需要把 `modules/disko.nix` 改成 MBR，并把 `modules/boot.nix` 的 systemd-boot 换成 GRUB。
- `modules/ssh.nix` 统一开启 OpenSSH、禁用密码登录，并从 `keys/authorized-keys.nix` 读取共用公钥；`desktop.nix` 只需保留通用硬件模板配置。

#### xps

XPS 也使用 disko + nixos-facter，磁盘设备已在 `hosts/xps.nix` 中设为 `/dev/nvme0n1`。重装前确认数据已备份；XPS 只有 USB 有线网卡时才能带入 kexec 后的网络（WiFi 无法带入 kexec 安装环境）。

```shell
cd /home/vincent/nixos
nix run github:nix-community/nixos-anywhere -- \
  --build-on local \
  -i /Users/vincent/.ssh/vps \
  --ssh-option IdentitiesOnly=yes \
  --ssh-option StrictHostKeyChecking=no \
  --ssh-option UserKnownHostsFile=/dev/null \
  --generate-hardware-config nixos-facter hosts/xps-facter.json \
  --flake "path:$PWD#xps" \
  root@<IP>
```

- `--build-on local` 在本机（x86_64 Linux，能构建 x86_64-linux 闭包的机器）构建，之后整个闭包推到目标机。Mac ARM 不能直接构建 x86_64-linux 的 derivations；如从 Mac 运行，需要配置 Linux builder，或让 XPS 已启动的 kexec 安装环境自行构建（`--build-on remote`，且先确保安装环境能访问 TUNA/cache 源）。
- `--generate-hardware-config nixos-facter` 会在目标机上生成硬件报告，写到 `hosts/xps-facter.json`，和 `desktop-facter.json` 一样由 `hardware.facter.reportPath` 引用。
- `path:$PWD` 让 flake 看到本地未提交的改动。
- 会清空 `/dev/nvme0n1` 整块磁盘；如果 XPS 只有 USB 有线网卡，kexec 后 RouterOS DHCP 可能分配新 IP（例如 `.16` → `.18`），`nixos-anywhere` 需要连接实际 IP，或先给有线网卡 MAC 在 RouterOS 做 Static Lease；也可以对已经进入 kexec 安装环境的新 IP 用 `--phases disko,install,reboot` 续装。
- 装完 openssh 已启用，`modules/ssh.nix` 统一配置 `vincent` 的共用公钥并禁用密码登录；`hosts/xps.nix` 额外允许 `root` 用同一公钥登录。可直接 `ssh -i ~/.ssh/vps vincent@<IP>`；初始密码 `1234`，第一次登录后执行 `passwd` 改掉。
- XPS 导入 `nixos-hardware` 的 `dell-xps-13-9310` 模块处理机型 quirk（psmouse、QCA6390 固件、Intel GPU、指纹、fwupd、TLP 等）；`xps.nix` 只保留 thermald、Wireshark 权限、Dell 模块黑名单、CPU 限频、root 公钥等私有配置，不要复制到通用 `desktop.nix`。
- `modules/power.nix` 暂时禁用 GNOME/GDM/logind 自动挂起和合盖挂起，避免 XPS 9310 suspend/resume 锁死；需要测试休眠时可手动执行 `systemctl suspend`。
- sing-box 配置位于 `/home/vincent/.config/sing-box/config.json`，不在 NixOS 配置里管理，清盘后会丢失需要重新放回；NixOS 上 TUN 需要显式设置：
  ```json
  "mtu": 1500,
  "stack": "gvisor"
  ```

#### facter
  ```shell
  nix run github:nix-community/nixos-facter > hosts/desktop-facter.json
  ```
- 硬件变化（换盘、换主板、换整台机器）后要重新生成；只改软件不用。
- xps 也使用 disko + nixos-facter：磁盘布局由 disko 管理（`my.disk.device = "/dev/nvme0n1"`），硬件报告为 `hosts/xps-facter.json`。


```shell
cd /home/vincent/nixos
nix run nixpkgs#git -- clone https://github.com/zheshigewenti/nixos.git
sudo chown -R vincent:users /home/vincent/nixos
# 重新生成硬件配置（硬件变化时运行）
sudo nix run nixpkgs#nixos-facter -- -o hosts/xps-facter.json
# 更新flake
nix flake update
# 验证部署
sudo nixos-rebuild build --flake .#xps
# 实际部署
sudo nixos-rebuild switch --flake .#xps
# 远程部署
sudo nixos-rebuild switch --flake github:zheshigewenti/nixos#xps
# 重新安装 systemd-boot
sudo nixos-rebuild boot --install-bootloader
```

#### 回滚

```shell
# 列出系统generation
sudo nix-env --list-generations --profile /nix/var/nix/profiles/system
# 只保留最后2个generation
sudo nix-env --delete-generations +2 --profile /nix/var/nix/profiles/system
# 回滚到上一个generation
sudo nixos-rebuild switch --rollback
```

#### 清理

```shell
# 删除旧generation并执行GC
sudo nix-collect-garbage -d
# 对store做硬链接去重
sudo nix store optimise
# 清理日志
sudo journalctl --rotate
sudo journalctl --vacuum-time=7d
```

#### 目录

```text
flake.nix
modules/
  init.nix            # 入口：聚合所有共享模块
  disko.nix           # 磁盘布局：GPT + 1G ESP + ext4 root
  boot.nix            # 内核、systemd-boot、/tmp 清理
  nix.nix             # Nix 设置、GC、cache
  network.nix         # 网络、时区、locale
  gnome.nix           # GNOME、GDM、Flatpak
  graphics.nix        # 通用图形设置
  system.nix          # journald、zram、swappiness
  packages.nix        # 用户和软件包
  steam.nix           # Steam
  fonts.nix           # 字体
  fcitx5.nix          # fcitx5
  nixvim.nix          # Neovim
  tmux.nix            # tmux
  zsh.nix             # zsh
hosts/
  configurations.nix  # flake-parts host 定义
  xps.nix
  xps-facter.json     # xps的硬件报告（nixos-facter 生成）
  desktop.nix         # 通用安装模板（disko + nixos-anywhere + facter）
  desktop-facter.json # desktop的硬件报告（nixos-facter 生成）
keys/
  authorized-keys.nix # 两台机器共用的SSH公钥
```

