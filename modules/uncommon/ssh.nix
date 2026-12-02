{ config, pkgs, ... }:
{
    # Enable the OpenSSH daemon.
    services.openssh = {
        enable = true;
        # Pin explicitly: keep sshd's port (22) open in the firewall even if
        # the nixpkgs default for openFirewall ever changes (no warning is
        # emitted on default changes, only on removed/renamed options).
        openFirewall = true;
        settings = {
            X11Forwarding = true;
            GatewayPorts = "no";
            PasswordAuthentication = false;
            PermitRootLogin = "no";
            KbdInteractiveAuthentication = false;
            AllowUsers = [ "lenni" ];
        };
    };
}
