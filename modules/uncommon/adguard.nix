{ config, pkgs, ... }:
{
  services.adguardhome = {
    enable = true;
    settings.http.address = "127.0.0.1:3000";
  };
  networking.nameservers = [ "127.0.0.1" ];
}
