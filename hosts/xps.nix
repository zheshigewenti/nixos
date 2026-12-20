{
  pkgs,
  inputs,
  ...
}: {
  imports = [
    inputs.nixos-hardware.nixosModules.dell-xps-13-9310
    ../modules/disko.nix
  ];

  networking.hostName = "xps";
  system.stateVersion = "25.11";

  # 磁盘布局由 disko 管理（与当前安装一致：1G ESP + ext4 root）
  my.disk.device = "/dev/nvme0n1";

  # 硬件配置由 nixos-facter 报告提供
  hardware.facter.reportPath = ./xps-facter.json;

  # root 公钥保留给 nixos-anywhere / 远程维护使用
  users.users.root.openssh.authorizedKeys.keys =
    import ../keys/authorized-keys.nix;

  # Intel 笔记本电源/温度管理
  services.thermald.enable = true;

  # tshark 抓包权限
  programs.wireshark = {
    enable = true;
    package = pkgs.tshark;
  };
  users.users.vincent.extraGroups = ["wireshark"];

  # Dell 风扇/背光模块在这台机器上有问题
  boot.blacklistedKernelModules = [
    "dell_wmi_ddv"
    "i8k"
    "dell_smm_hwmon"
    "dell_smm"
  ];

  # 限制 CPU 最大性能（限制发热/风扇噪声）
  systemd.tmpfiles.rules = [
    "w /sys/devices/system/cpu/intel_pstate/max_perf_pct - - - - 80"
    "w /sys/devices/system/cpu/intel_pstate/no_turbo - - - - 1"
  ];
}
