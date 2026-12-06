{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.services.lucky-lillia-bot;
  hardening = import ../../lib/service-hardening.nix { inherit lib; };
  pluginArgs = lib.concatMap (name: [
    "--plugin"
    name
  ]) cfg.plugins;
in
{
  options.services.lucky-lillia-bot = {
    enable = lib.mkEnableOption "Lucky Lillia Bot in headless mode";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../pkgs/lucky-lillia-bot { };
      defaultText = lib.literalExpression "pkgs.kkkykin.lucky-lillia-bot";
      description = "Lucky Lillia Bot package to run.";
    };

    dataDir = lib.mkOption {
      type = lib.types.path;
      default = "/var/lib/lucky-lillia-bot";
      description = ''
        Working directory. Lucky Lillia Bot stores its configuration, plugins,
        login sessions, logs and WebUI password in the data/ subdirectory.
        These files remain writable so they can be managed through the WebUI.
      '';
    };

    user = lib.mkOption {
      type = lib.types.str;
      default = "lucky-lillia-bot";
      description = "System user running Lucky Lillia Bot.";
    };

    group = lib.mkOption {
      type = lib.types.str;
      default = "lucky-lillia-bot";
      description = "System group running Lucky Lillia Bot.";
    };

    webuiHost = lib.mkOption {
      type = lib.types.str;
      default = "127.0.0.1";
      description = "WebUI listen address.";
    };

    webuiPort = lib.mkOption {
      type = lib.types.port;
      default = 3080;
      description = "WebUI port shared by all bot instances.";
    };

    plugins = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [ "@luckylillia-dev/plugin-nt-protocol" ];
      description = ''
        npm plugin names to install if missing and enable on startup. Installing
        plugins requires network access on first use. Leave empty to manage
        plugins through the WebUI. QQ account login requires the NTQQ protocol
        plugin and an Auth Token; OneBot 11 and Milky are separate plugins.
      '';
    };

    environment = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = { };
      example = {
        NTQQ_ACCOUNT = "123456789";
      };
      description = ''
        Additional environment variables. Use environmentFile for secrets;
        values declared here are stored in the Nix store.
      '';
    };

    environmentFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      example = "/run/secrets/lucky-lillia-bot";
      description = ''
        Runtime environment file containing secrets, such as AUTH_TOKEN.
        Use a string path to keep its contents out of the Nix store.
      '';
    };

    extraArgs = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      example = [
        "--ntqq-account=123456789"
        "--debug"
      ];
      description = "Additional arguments passed to Lucky Lillia Bot.";
    };

    extraPackages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      description = "Additional programs available to plugins through PATH.";
    };

    openFirewall = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = ''
        Open the WebUI TCP port. Set webuiHost to a reachable address for remote
        access. Protocol adapter ports should be opened separately when needed.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    users.users.${cfg.user} = {
      isSystemUser = true;
      group = cfg.group;
      home = cfg.dataDir;
    };
    users.groups.${cfg.group} = { };

    systemd.tmpfiles.rules = [
      "d ${cfg.dataDir} 0700 ${cfg.user} ${cfg.group} -"
    ];

    systemd.services.lucky-lillia-bot = {
      description = "Lucky Lillia Bot (headless)";
      wantedBy = [ "multi-user.target" ];
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];

      environment = cfg.environment // {
        HOME = cfg.dataDir;
        LLBOT_WEBUI_HOST = cfg.webuiHost;
        LLBOT_WEBUI_PORT = toString cfg.webuiPort;
      };
      path = cfg.extraPackages;

      script = ''
        exec ${lib.getExe cfg.package} ${
          lib.escapeShellArgs ([ "--ntqq-mode=direct" ] ++ pluginArgs ++ cfg.extraArgs)
        }
      '';

      serviceConfig = hardening // {
        Type = "simple";
        User = cfg.user;
        Group = cfg.group;
        WorkingDirectory = cfg.dataDir;
        StateDirectory = lib.mkIf (cfg.dataDir == "/var/lib/lucky-lillia-bot") "lucky-lillia-bot";
        StateDirectoryMode = "0700";
        ReadWritePaths = [ cfg.dataDir ];
        EnvironmentFile = lib.mkIf (cfg.environmentFile != null) cfg.environmentFile;
        Restart = "on-failure";
        RestartSec = 5;
      };
    };

    networking.firewall.allowedTCPPorts = lib.mkIf cfg.openFirewall [ cfg.webuiPort ];
  };
}
