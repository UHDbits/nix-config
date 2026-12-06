{
  config,
  inputs,
  lib,
  pkgs,
  ...
}:
let
  # Clients (CLI, desktop app, web UI) connect to the usual Lemonade port, which only a
  # socket listens on. lemond itself runs on the internal port and only while in use.
  port = 13305;
  internalPort = 13306;

  waitForLemond = pkgs.writeShellScript "wait-for-lemond" ''
    for _ in {1..120}; do
      [ -z "''${MAINPID:-}" ] || kill -0 "$MAINPID" 2>/dev/null || exit 1
      (exec 3<>/dev/tcp/127.0.0.1/${toString internalPort}) 2>/dev/null && exit 0
      ${lib.getExe' pkgs.coreutils "sleep"} 0.5
    done
    echo "lemond did not open port ${toString internalPort}" >&2
    exit 1
  '';
in
{
  imports = [ inputs.nix-amd-ai.nixosModules.default ];

  hardware.amd-npu = {
    enable = true;
    enableROCm = true;
    enableVulkan = true;
    gpuTarget = "gfx1151";
    lemonade = {
      autoStart = false;
      host = "127.0.0.1";
      port = internalPort;
      # Unload models after 5 idle minutes so the GPU memory goes back to the desktop.
      settings.auto_evict = true;
      user = "uhdbits";
    };
  };

  nix.settings = {
    extra-substituters = [ "https://nix-amd-ai.cachix.org" ];
    extra-trusted-public-keys = [
      "nix-amd-ai.cachix.org-1:F4OU4vw/lV2oiG6SBHZ+nqjl4EFJuqI4X9A7pvaBmhQ="
    ];
  };

  # The first connection to the port starts lemond; once no connection has been open for
  # 15 minutes the proxy exits, and lemond stops with it.
  systemd = {
    services = {
      lemond = {
        # Runtime-installed backends such as Loom ship as wheels.
        path = [ pkgs.unzip ];
        serviceConfig.ExecStartPost = waitForLemond;
        unitConfig.StopWhenUnneeded = true;
      };
      lemonade-proxy = {
        after = [ "lemond.service" ];
        description = "Start Lemonade on first connection";
        requires = [ "lemond.service" ];
        serviceConfig = {
          DynamicUser = true;
          ExecStart = "${config.systemd.package}/lib/systemd/systemd-socket-proxyd --exit-idle-time=15min 127.0.0.1:${toString internalPort}";
        };
      };
    };
    sockets.lemonade-proxy = {
      listenStreams = [ "127.0.0.1:${toString port}" ];
      wantedBy = [ "sockets.target" ];
    };
    # TheNoise's runtime-installed launcher starts with #!/bin/bash.
    tmpfiles.rules = [ "L+ /bin/bash - - - - ${pkgs.bash}/bin/bash" ];
  };

  users.users.uhdbits.extraGroups = [
    "render"
    "video"
  ];
}
