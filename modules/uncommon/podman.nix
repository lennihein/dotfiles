{ config, pkgs, ... }:
{
  # Podman container virtualization
  virtualisation.podman = {
    enable = true;
    dockerSocket.enable = true;
  };
  users.users.lenni.extraGroups = [ "docker" ]; # For podman docker socket compatibility
}
