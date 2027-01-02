{
  inputs,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
    inputs.nixos-hardware.nixosModules.common-gpu-amd
    inputs.nixos-hardware.nixosModules.common-pc-ssd
  ];

  boot = {
    initrd.availableKernelModules = [ "usb_storage" ];
    kernelParams = [
      "nmi_watchdog=0"
      # Allow up to 56 GiB of unified memory for dynamic GTT/GPU allocation (4 KiB pages).
      "ttm.page_pool_size=14680064"
      "ttm.pages_limit=14680064"
    ];
  };
  hardware = {
    amdgpu = {
      opencl.enable = true;
    };
    sensor.iio.enable = true;
  };

  # Let the rear light controller sleep. The keyboard (0b05:1a30) stays awake to avoid lost keypresses.
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", ATTR{idVendor}=="0b05", ATTR{idProduct}=="18c6", ATTR{power/control}="auto"
  '';

  systemd.services = {
    # ACPI processor cooling stores cpuinfo_max_freq as a frequency cap. A thermal update while
    # power-saver has boost off (e.g. on resume) pins every core at the 3 GHz base clock after
    # boost returns. Rewriting the current cooling state on profile changes recomputes the cap.
    cpu-thermal-limit-refresh = {
      after = [ "tuned-ppd.service" ];
      description = "Recompute ACPI processor thermal frequency limits";
      script = ''
        # One Processor device recomputes the limit for every CPU in the package.
        dev=$(grep -lx Processor /sys/class/thermal/cooling_device*/type | head -n 1)
        [ -n "$dev" ] || exit 0
        dev=''${dev%/type}
        refresh() {
          read -r state < "$dev/cur_state"
          echo "$state" > "$dev/cur_state"
        }
        refresh
        ${lib.getExe' pkgs.glib "gdbus"} monitor --system \
          --dest org.freedesktop.UPower.PowerProfiles \
          --object-path /org/freedesktop/UPower/PowerProfiles |
          while read -r _; do refresh; done
        # The monitor only ends when it loses the bus; fail so systemd restarts it.
        exit 1
      '';
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
      };
      wantedBy = [ "graphical.target" ];
    };

    # The GL9755 microSD reader has no runtime PM in sdhci-pci-gli and keeps its root port
    # in D0. Removing it at boot lets the port enter D3cold; PCI rescan brings it back if needed.
    disable-sdcard-reader = {
      description = "Remove unused GL9755 SD card reader from the PCI bus";
      script = ''
        for dev in /sys/bus/pci/devices/*; do
          [ "$(cat "$dev/vendor" 2>/dev/null)" = "0x17a0" ] || continue
          [ "$(cat "$dev/device" 2>/dev/null)" = "0x9755" ] || continue
          echo 1 > "$dev/remove"
        done
      '';
      serviceConfig = {
        RemainAfterExit = true;
        Type = "oneshot";
      };
      wantedBy = [ "multi-user.target" ];
    };
  };
}
