{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    optional
    optionals
    types
    ;
  btrfsDevice = if luksEnabled then "/dev/mapper/${cfg.luks.name}" else cfg.device;
  btrfsDeviceUnit = "${utils.escapeSystemdPath btrfsDevice}.device";
  btrfsOptions = subvolume: [
    "compress=zstd"
    "noatime"
    "subvol=${subvolume}"
  ];
  cfg = config.storage;
  cryptsetupUnit = "systemd-cryptsetup@${utils.escapeSystemdPath cfg.luks.name}.service";
  luksEnabled = cfg.luks.mode != "none";
in
{
  options.storage = {
    bootDevice = mkOption {
      default = null;
      description = "EFI system partition.";
      example = "/dev/disk/by-partuuid/replace-me";
      type = types.nullOr types.str;
    };
    device = mkOption {
      default = null;
      description = "Btrfs device, or the LUKS2 container when encryption is enabled.";
      example = "/dev/disk/by-partuuid/replace-me";
      type = types.nullOr types.str;
    };
    enable = mkEnableOption "the manually-created Btrfs storage layout";
    impermanence.enable = mkOption {
      default = true;
      description = "Replace the root subvolume on boot.";
      type = types.bool;
    };
    luks = {
      allowDiscards = mkOption {
        default = true;
        description = "Pass Btrfs TRIM requests through dm-crypt to the SSD.";
        type = types.bool;
      };
      mode = mkOption {
        default = "none";
        description = "LUKS2 unlock method; TPM2+PIN mode requires Secure Boot and still permits passphrase fallback.";
        type = types.enum [
          "none"
          "passphrase"
          "tpm2-pin"
        ];
      };
      name = mkOption {
        default = "cryptroot";
        description = "dm-crypt mapping name.";
        type = types.str;
      };
    };
  };

  config = mkIf cfg.enable {
    assertions = [
      {
        assertion = cfg.device != null && cfg.bootDevice != null;
        message = "storage.device and storage.bootDevice must name the manually-created GPT partitions.";
      }
      {
        assertion = builtins.match "[A-Za-z0-9_-]+" cfg.luks.name != null;
        message = "storage.luks.name may contain only letters, digits, underscores, and hyphens.";
      }
      {
        assertion = cfg.luks.mode != "tpm2-pin" || config.secureBoot.enable;
        message = "storage.luks.mode = \"tpm2-pin\" requires secureBoot.enable = true.";
      }
    ];

    boot.initrd = {
      luks.devices = mkIf luksEnabled {
        "${cfg.luks.name}" = {
          allowDiscards = cfg.luks.allowDiscards;
          # dm-crypt's queues only add latency and wakeups on SSDs.
          bypassWorkqueues = true;
          crypttabExtraOpts = optionals (cfg.luks.mode == "tpm2-pin") [
            "tpm2-device=auto"
            "tpm2-pin=yes"
          ];
          device = cfg.device;
        };
      };
      supportedFilesystems = [ "btrfs" ];
      systemd = {
        initrdBin = [
          pkgs.btrfs-progs
          pkgs.coreutils
          pkgs.util-linux.mount
        ];
        services.root-rotation = mkIf cfg.impermanence.enable {
          after = [ btrfsDeviceUnit ] ++ optional luksEnabled cryptsetupUnit;
          before = [ "sysroot.mount" ];
          description = "Replace the root Btrfs subvolume";
          requiredBy = [ "sysroot.mount" ];
          requires = [ btrfsDeviceUnit ] ++ optional luksEnabled cryptsetupUnit;
          script = ''
            mkdir -p /mnt
            mount -o subvolid=5 ${btrfsDevice} /mnt
            # root is missing if an earlier boot was cut off before recreating it.
            if [ -e /mnt/root ]; then
              btrfs subvolume delete --recursive /mnt/root
            fi
            btrfs subvolume create /mnt/root
            umount /mnt
          '';
          serviceConfig = {
            # Later mount transactions must not rotate an already-mounted root again.
            RemainAfterExit = true;
            Type = "oneshot";
          };
          unitConfig.DefaultDependencies = "no";
        };
        tpm2.enable = cfg.luks.mode == "tpm2-pin";
      };
    };

    environment.persistence."/persist" = {
      directories = [
        "/var/lib/nixos"
        "/var/lib/systemd"
        "/var/log"
      ];
      enable = true;
      files = [
        "/etc/machine-id"
        "/etc/ssh/ssh_host_ed25519_key"
        "/etc/ssh/ssh_host_ed25519_key.pub"
      ];
      hideMounts = true;
    };

    fileSystems = {
      "/" = {
        device = btrfsDevice;
        fsType = "btrfs";
        options = btrfsOptions "root";
      };
      "/.swap" = {
        device = btrfsDevice;
        fsType = "btrfs";
        options = [
          "noatime"
          "nodatacow"
          "nodatasum"
          "subvol=swap"
        ];
      };
      "/boot" = {
        device = cfg.bootDevice;
        fsType = "vfat";
        options = [ "umask=0077" ];
      };
      "/home" = {
        device = btrfsDevice;
        fsType = "btrfs";
        options = btrfsOptions "home";
      };
      "/nix" = {
        device = btrfsDevice;
        fsType = "btrfs";
        neededForBoot = true;
        options = btrfsOptions "nix";
      };
      "/persist" = {
        device = btrfsDevice;
        fsType = "btrfs";
        neededForBoot = true;
        options = btrfsOptions "persist";
      };
    };

    services.btrfs.autoScrub = {
      enable = true;
      fileSystems = [ "/" ];
    };

    systemd = {
      sleep.settings.Sleep = {
        AllowHibernation = false;
        AllowHybridSleep = false;
        AllowSuspendThenHibernate = false;
      };
      tmpfiles.rules = [ "d /persist/secrets 0700 root root -" ];
    };
  };
}
