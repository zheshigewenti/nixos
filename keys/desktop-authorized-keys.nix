# desktop 的 SSH 授权公钥，装完即可远程登录，不用再碰实体机。
#
# 用法：把目标机或日常使用的 `~/.ssh/*.pub` 输出替换下面的占位内容。
# 每行一个公钥，导出为一个 Nix 列表。
[
  "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIBcihLrBD+neIj/jQlIlZTDOKmrf2QQMj+1TTU++zWNZ vincent@mac"
]
