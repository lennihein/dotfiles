{ config, pkgs, pkgsMaster, ... }:
{
  home.packages = with pkgs; [
    ghidra-bin meld
    # CLI tools
    gh
    todoist
    uv
    pkgsMaster.antigravity-cli
  ];
}
