{...}: {
  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "prohibit-password";
    };
  };

  users.users.vincent.openssh.authorizedKeys.keys =
    import ../keys/authorized-keys.nix;
}
