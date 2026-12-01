{ config, pkgs, lib, ... }:
let
  # Static copy of Tailscale's default DERP map. With the default
  # derp.urls, headscale fetches https://controlplane.tailscale.com/derpmap/default
  # at startup and exits fatally when the fetch fails. During activation
  # AdGuard Home (127.0.0.1:53) is not serving DNS yet, so the lookup failed,
  # headscale.service died, and switch-to-configuration aborted the whole
  # deploy with "failed (status 4)". Loading the map from a local file removes
  # the startup network dependency entirely.
  derpMapJson = pkgs.fetchurl {
    url = "https://controlplane.tailscale.com/derpmap/default";
    hash = "sha256-slhw/ASdUAaudlcpwEd8EVfSq5uKaJLr4LNQ0MgMqQw=";
  };

  # headscale parses derp.paths files with gopkg.in/yaml.v3 into
  # tailcfg.DERPMap. Those structs carry no yaml tags, so yaml.v3 expects
  # the lowercased Go field names ("regions", "regionid", "hostname", ...)
  # and unquoted integer region IDs. The controlplane endpoint instead
  # serves JSON marshaled with Go's default field names ("Regions",
  # "RegionID", ...), which yaml.v3 silently drops, leaving the DERPMap
  # empty and making headscale exit with "initial DERPMap is empty".
  # Re-render the fetched map as YAML with lowercased keys and numeric
  # region keys. The conversion runs at build time: reading the fetchurl
  # output during evaluation (builtins.readFile) is import-from-derivation
  # and breaks `nix flake check --no-build`, which evaluates the NixOS
  # configurations in pure mode without building anything.
  renderDerpMap = pkgs.writeText "render-derpmap.py" ''
    import json
    import sys

    import yaml


    def convert(value):
      if isinstance(value, dict):
        out = {}
        for key, val in value.items():
          key = key.lower()
          if key.isdigit():
            key = int(key)
          out[key] = convert(val)
        return out
      if isinstance(value, list):
        return [convert(item) for item in value]
      return value


    with open(sys.argv[1]) as f:
      data = json.load(f)
    sys.stdout.write(yaml.safe_dump(convert(data), sort_keys=False, allow_unicode=True))
  '';

  derpMap = pkgs.runCommand "derpmap-default.yaml"
    {
      nativeBuildInputs = [ (pkgs.python3.withPackages (ps: [ ps.pyyaml ])) ];
    }
    ''
      python3 ${renderDerpMap} ${derpMapJson} > "$out"
    '';
in
{
  # Enable Headscale control server
  services.headscale = {
    enable = true;
    address = "127.0.0.1";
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
      policy = {
        mode = "database";
      };
    };
  };

  systemd.services.headscale = {
    after = [ "network-online.target" "adguardhome.service" ];
    wants = [ "network-online.target" ];
  };
}
