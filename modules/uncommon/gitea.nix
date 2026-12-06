{ config, lib, pkgs, ... }:
{
  # Gitea self-hosted Git service
  services.gitea = {
    enable = true;
    settings.server = {
      ROOT_URL = "https://git.lennihein.com/";
      HTTP_ADDR = "127.0.0.1";
      HTTP_PORT = 3002;
    };
    settings.service = {
      DISABLE_REGISTRATION = true;
    };
  };

  # Git-over-SSH goes through the system sshd on port 22 (no built-in SSH
  # server, no custom port, no client-side ssh config needed): Gitea runs as
  # `gitea` (home /var/lib/gitea) and manages ~gitea/.ssh/authorized_keys,
  # where each registered key is locked to a forced `gitea serv` command.
  # Allow that user here - only Gitea hosts import this module, so the shared
  # modules/uncommon/ssh.nix stays locked to real login users - and restrict
  # the user at the sshd level as belt and suspenders.
  services.openssh.settings.AllowUsers = lib.mkAfter [ "gitea" ];
  services.openssh.extraConfig = ''
    Match User gitea
      AllowTcpForwarding no
      AllowAgentForwarding no
      X11Forwarding no
      PermitTTY no
      PasswordAuthentication no
  '';
}
