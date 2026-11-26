{
  config,
  pkgs,
  lib,
  ...
}:
{
  services.authelia.instances.main = {
    enable = true;

    # Secrets files generated on startup by our preStart script
    secrets = {
      jwtSecretFile = "/var/lib/authelia-main/jwt-secret";
      sessionSecretFile = "/var/lib/authelia-main/session-secret";
      storageEncryptionKeyFile = "/var/lib/authelia-main/storage-key";
    };

    settings = {
      theme = "dark";
      default_2fa_method = ""; # Allow logging in with 1FA directly without forcing TOTP setup

      server = {
        address = "tcp://0.0.0.0:9091";
      };

      log = {
        level = "info";
      };

      authentication_backend = {
        file = {
          path = "/var/lib/authelia-main/users.yml";
          password = {
            algorithm = "argon2id";
          };
        };
      };

      storage = {
        local = {
          path = "/var/lib/authelia-main/db.sqlite3";
        };
      };

      session = {
        name = "authelia_session";
        same_site = "lax";
        inactivity = "1h";
        expiration = "12h";
        remember_me = "30d";
        cookies = [
          {
            domain = "lennihein.com";
            authelia_url = "https://auth.bes.lennihein.com";
          }
        ];
      };

      access_control = {
        default_policy = "one_factor"; # 1FA password access only for simple testing
        rules = [
          {
            domain = [
              "punch.sobek.lennihein.com"
              "punch.bes.lennihein.com"
            ];
            resources = [
              "^/api/(watch|agent|health)(/.*)?$"
            ];
            policy = "bypass";
          }
          {
            # PWA install assets: Chrome fetches the manifest and icons during
            # the installability check and a redirect to the login page breaks
            # install. /sw.js stays protected (SW script fetches send cookies).
            # Exact paths only, not all of /static/*.
            domain = [
              "punch.sobek.lennihein.com"
              "punch.bes.lennihein.com"
            ];
            resources = [
              "^/manifest\\.json$"
              "^/static/(punch_icon\\.svg|icon-192\\.png|icon-512\\.png|icon-maskable-512\\.png|apple-touch-icon\\.png)$"
            ];
            policy = "bypass";
          }
          {
            domain = "secure.bes.lennihein.com";
            policy = "two_factor";
          }
          {
            domain = [
              "terminal.bes.lennihein.com"
              "terminal-seth.bes.lennihein.com"
              "terminal-sobek.bes.lennihein.com"
              "headplane.bes.lennihein.com"
            ];
            policy = "one_factor";
            subject = [ [ "group:admins" ] ];
          }
        ];
      };

      webauthn = {
        enable_passkey_login = true;
      };

      notifier = {
        disable_startup_check = true;
        filesystem = {
          filename = "/var/lib/authelia-main/notification.txt";
        };
      };
    };
  };
}
