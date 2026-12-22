{
  # zswap compresses pages in RAM before they reach the swapfile.
  boot.kernelParams = [
    "zswap.compressor=zstd"
    "zswap.enabled=1"
    "zswap.max_pool_percent=10"
  ];

  swapDevices = [
    {
      device = "/.swap/swapfile";
      priority = 0;
      size = 16384;
    }
  ];
}
