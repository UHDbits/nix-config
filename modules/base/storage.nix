{
  config,
  lib,
  utils,
  ...
}:
let
  inherit (lib) mkOption types;
  cfg = config.storage;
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
  };

  config = {
    boot.initrd = {
      luks.devices.cryptroot = {
        inherit (cfg) device;
        # Pass Btrfs TRIM requests through dm-crypt to the SSD.
        allowDiscards = true;
        # dm-crypt's queues only add latency and wakeups on SSDs.
        bypassWorkqueues = true;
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
        # The disk is unlocked with a passphrase only.
        tpm2.enable = false;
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
        "/etc/ssh/ssh_host_ed25519_key"
        "/etc/ssh/ssh_host_ed25519_key.pub"
      ];
      hideMounts = true;
    };

    fileSystems = {
      "/" = subvolume "root";
      "/.swap" = subvolume "swap" // {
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
