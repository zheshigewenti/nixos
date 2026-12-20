{lib, ...}: {
  # 临时禁用自动挂起，避免 XPS 9310 在 suspend/resume 时进入 EC 锁死状态
  # 需要测试休眠时再手动执行 systemctl suspend，或临时移除本模块
  services.displayManager.gdm.autoSuspend = false;

  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
    IdleAction = "ignore";
  };

  programs.dconf.profiles.user.databases = [
    {
      settings = {
        "org/gnome/settings-daemon/plugins/power" = {
          sleep-inactive-ac-type = "nothing";
          sleep-inactive-battery-type = "nothing";
          sleep-inactive-ac-timeout = lib.gvariant.mkInt32 0;
          sleep-inactive-battery-timeout = lib.gvariant.mkInt32 0;
        };
      };
    }
  ];
}
