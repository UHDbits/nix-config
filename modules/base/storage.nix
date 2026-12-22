{
  config,
  lib,
  utils,
  ...
}:
let
  inherit (lib) mkOption optionals types;
  cfg = config.storage;
  tpm = cfg.luks.mode == "tpm2-pin";
  btrfsDevice = "/dev/mapper/cryptroot";
  btrfsUnits = [
    "${utils.escapeSystemdPath btrfsDevice}.device"
    "systemd-cryptsetup@cryptroot.service"
  ];
  subvolume = name: {
    device = btrfsDevice;
    fsType = "btrfs";
    options = [
      "compress=zstd"
      "noatime"
      "subvol=${name}"
    ];
  };
in
{
  options.storage = {
    bootDevice = mkOption {
      description = "EFI system partition.";
      example = "/dev/disk/by-partuuid/replace-me";
      type = types.str;
    };
    device = mkOption {
      description = "LUKS2 partition holding the Btrfs file system.";
      example = "/dev/disk/by-partuuid/replace-me";
      type = types.str;
    };
    luks.mode = mkOption {
      default = "passphrase";
      description = "LUKS2 unlock method; tpm2-pin requires Secure Boot and still accepts a passphrase.";
      type = types.enum [
        "passphrase"
        "tpm2-pin"
      ];
    };
  };

  config = {
    assertions = [
      {
        assertion = tpm -> config.secureBoot.enable;
        message = "storage.luks.mode = \"tpm2-pin\" requires secureBoot.enable = true.";
      }
    ];

    boot.initrd = {
      luks.devices.cryptroot = {
        inherit (cfg) device;
        # Pass Btrfs TRIM requests through dm-crypt to the SSD.
        allowDiscards = true;
        # dm-crypt's queues only add latency and wakeups on SSDs.
        bypassWorkqueues = true;
        crypttabExtraOpts = optionals tpm [
          "tpm2-device=auto"
          "tpm2-pin=yes"
        ];
      };
      systemd = {
        services.root-rotation = {
          after = btrfsUnits;
          before = [ "sysroot.mount" ];
          description = "Replace the root Btrfs subvolume";
          requiredBy = [ "sysroot.mount" ];
          requires = btrfsUnits;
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
        tpm2.enable = tpm;
      };
    };

    environment.persistence."/persist" = {
      directories = [
        "/var/lib/nixos"
        "/var/lib/systemd"
        "/var/log"
      ];
      files = [
        "/etc/machine-id"
      ];
      hideMounts = true;
    };

    fileSystems = {
      "/" = subvolume "root";
      "/.swap" = subvolume "swap";
      "/boot" = {
        device = cfg.bootDevice;
        fsType = "vfat";
        options = [ "umask=0077" ];
      };
      "/home" = subvolume "home";
      "/nix" = subvolume "nix";
      "/persist" = subvolume "persist" // {
        neededForBoot = true;
      };
    };

    services.btrfs.autoScrub.enable = true;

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
