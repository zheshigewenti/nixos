{...}: {
  networking.networkmanager.enable = true;
  # 网络统一交给 NetworkManager，避免 facter 再为物理接口生成一套 DHCP 配置
  hardware.facter.detected.dhcp.enable = false;
  time.timeZone = "Asia/Shanghai";
  i18n.defaultLocale = "zh_CN.UTF-8";
}
