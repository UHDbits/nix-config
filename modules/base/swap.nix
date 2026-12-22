{ config, lib, ... }:
let
  inherit (lib) mkOption types;
  cfg = config.swap;
  zram = cfg.mode == "zram+file";
in
{
  options.swap = {
    mode = mkOption {
      default = "zswap+file";
      description = "What compresses pages in RAM before they reach the swapfile.";
      type = types.enum [
        "zram+file"
        "zswap+file"
      ];
    };
    zramSizeMiB = mkOption {
      description = "Logical zram capacity in MiB; required with zram+file.";
      type = types.ints.positive;
    };
  };

  config = {
    boot.kernelParams =
      if zram then
        [ "zswap.enabled=0" ]
      else
        [
          "zswap.compressor=zstd"
          "zswap.enabled=1"
          "zswap.max_pool_percent=10"
        ];

    swapDevices = [
      {
        device = "/.swap/swapfile";
        size = 16384;
      }
    ];

    # Its default priority is above the swapfile's, so it fills first.
    zramSwap = lib.mkIf zram {
      enable = true;
      memoryMax = cfg.zramSizeMiB * 1024 * 1024;
      memoryPercent = 100;
    };
  };
}
