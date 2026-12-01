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
  # region keys.
  lowerKeys = v:
    if lib.isAttrs v then
      lib.listToAttrs (map (n: {
        name = lib.toLower n;
        value = lowerKeys v.${n};
      }) (lib.attrNames v))
    else if lib.isList v then
      map lowerKeys v
    else
      v;

  renderYaml = render 0;
  render = indent: v:
    let
      pad = lib.concatStringsSep "" (lib.genList (_: "  ") indent);
      key = k: if builtins.match "[0-9]+" k != null then k else builtins.toJSON k;
      scalar = s: if s == null then "null" else builtins.toJSON s;
      complex = x: lib.isAttrs x || lib.isList x;
    in
    if lib.isAttrs v then
      lib.concatStringsSep "\n" (lib.mapAttrsToList (k: val:
        if complex val
        then "${pad}${key k}:\n${render (indent + 1) val}"
        else "${pad}${key k}: ${scalar val}"
      ) v)
    else if lib.isList v then
      lib.concatStringsSep "\n" (map (item:
        if complex item
        then "${pad}-\n${render (indent + 1) item}"
        else "${pad}- ${scalar item}"
      ) v)
    else
      scalar v;

  derpMap = pkgs.writeText "derpmap-default.yaml" (
    renderYaml (lowerKeys (builtins.fromJSON (builtins.readFile derpMapJson)))
  );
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
