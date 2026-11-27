{ config, pkgs, ... }:
let
  # Static copy of Tailscale's default DERP map. With the default
  # derp.urls, headscale fetches https://controlplane.tailscale.com/derpmap/default
  # at startup and exits fatally when the fetch fails. During activation
  # AdGuard Home (127.0.0.1:53) is not serving DNS yet, so the lookup failed,
  # headscale.service died, and switch-to-configuration aborted the whole
  # deploy with "failed (status 4)". Loading the map from a local file removes
  # the startup network dependency entirely.
  derpMap = pkgs.fetchurl {
    url = "https://controlplane.tailscale.com/derpmap/default";
    hash = "sha256-slhw/ASdUAaudlcpwEd8EVfSq5uKaJLr4LNQ0MgMqQw=";
  };
in
{
  # Enable Headscale control server
  services.headscale = {
    enable = true;
    address = "0.0.0.0";
    port = 3001;
    user = "lenni";
    settings = {
      server_url = "https://vpn.bes.lostinthe.cloud";
      dns = {
        nameservers.global = [ "100.64.0.2" ];
        override_local_dns = true;
        magic_dns = false;
      };
      derp = {
        urls = [ ];
        paths = [ derpMap ];
        auto_update_enabled = false;
      };
    };
  };

  systemd.services.headscale = {
    after = [ "network-online.target" "adguardhome.service" ];
    wants = [ "network-online.target" ];
  };
}
