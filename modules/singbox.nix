# 配置：/home/vincent/.config/sing-box/config.json
#sudo systemctl restart sing-box
# 配置为 TUN 全局模式（见家目录 config.json）：
#   - tun，MTU 1500，stack 必须显式 gvisor（system 栈在此内核上 TCP 不通）
#   - 局域网 192.168.0.0/16 排除，避免切断 SSH
#   - DNS 优先 1.1.1.1，由 hijack-dns 接管分流
{pkgs, ...}: {
  environment.systemPackages = [pkgs.sing-box];

  systemd.services.sing-box = {
    description = "sing-box (config: /home/vincent/.config/sing-box/config.json)";
    wantedBy = ["multi-user.target"];
    after = ["network-online.target"];
    wants = ["network-online.target"];

    serviceConfig = {
      ExecStart = "${pkgs.sing-box}/bin/sing-box run -c /home/vincent/.config/sing-box/config.json";
      Restart = "on-failure";
      RestartSec = 3;
      User = "root";
      StateDirectory = "sing-box";
      WorkingDirectory = "/var/lib/sing-box";
      LimitNOFILE = "infinity";
    };
  };

  # DNS 指向公网服务器，由 TUN 的 hijack-dns 接管做分流
  networking.networkmanager.insertNameservers = ["1.1.1.1"];

}
