{
  config,
  lib,
  pkgs,
  utils,
  ...
}:
let
  acTimers =
    lib.optionals config.services.btrfs.autoScrub.enable (
      map (
        fs: "btrfs-scrub@${utils.escapeSystemdPath fs}.timer"
      ) config.services.btrfs.autoScrub.fileSystems
    )
    ++ lib.optional config.services.fstrim.enable "fstrim.timer"
    ++ lib.optional config.programs.nh.clean.enable "nh-clean.timer"
    ++ lib.optional config.services.fwupd.enable "fwupd-refresh.timer";
  acUnitConditions = lib.mkMerge [
    (lib.mkIf config.services.btrfs.autoScrub.enable {
      "btrfs-scrub@".unitConfig.ConditionACPower = true;
    })
    (lib.mkIf config.services.fstrim.enable {
      fstrim.unitConfig.ConditionACPower = true;
    })
    (lib.mkIf config.services.fwupd.enable {
      fwupd-refresh.unitConfig.ConditionACPower = true;
    })
    (lib.mkIf config.programs.nh.clean.enable {
      nh-clean.unitConfig.ConditionACPower = true;
    })
  ];
in
{
  services = {
    tuned = {
      enable = true;
      ppdSettings = {
        battery = {
          balanced = "laptop-balanced-battery";
          power-saver = "laptop-powersave-battery";
        };
        profiles = {
          balanced = "balanced";
          performance = "throughput-performance";
          power-saver = "laptop-powersave";
        };
      };
      ppdSupport = true;
      profiles = {
        # Like balanced-battery, but keeps panel_power_savings=0 from balanced
        # (Linux 7.4 amdgpu's hwss_should_skip_abm_immediate_disable prevents turning ABM back off).
        laptop-balanced-battery = {
          cpu = {
            boost = 1;
            energy_performance_preference = "balance_power";
          };
          main = {
            include = "balanced";
            summary = "Balanced battery profile without panel ABM";
          };
        };
        # Low-power profile on AC: drops powersave's legacy iwpriv script and keeps ABM off.
        laptop-powersave = {
          acpi.platform_profile = "low-power|quiet";
          audio.timeout = 10;
          cpu = {
            boost = 0;
            energy_perf_bias = "powersave|power";
            energy_performance_preference = "power";
            governor = "schedutil|conservative|powersave";
          };
          main.summary = "Low-power profile for AMD laptops";
          scsi_host.alpm = "med_power_with_dipm";
          sysctl."kernel.nmi_watchdog" = 0;
          video.panel_power_savings = 0;
        };
        # Battery power-saver: adds low GPU DPM clocks and longer writeback while keeping ABM off.
        laptop-powersave-battery = {
          main = {
            include = "laptop-powersave";
            summary = "Battery low-power profile with low GPU DPM and longer writeback";
          };
          sysctl."vm.dirty_writeback_centisecs" = 1500;
          sysfs."/sys/class/drm/card*/device/power_dpm_force_performance_level" = "low";
        };
      };
    };
    udev.extraRules = lib.mkIf (acTimers != [ ]) ''
      ACTION=="change", SUBSYSTEM=="power_supply", ENV{POWER_SUPPLY_TYPE}!="Battery", RUN+="${lib.getExe' pkgs.systemd "systemctl"} start --no-block ac-maintenance-timers.service"
    '';
    upower.enable = true;
  };

  systemd = {
    services = lib.mkMerge [
      acUnitConditions
      {
        # Starting the Persistent=true timers on AC catches up missed runs; stopping them on
        # battery prevents their stamp files from advancing without running the service.
        ac-maintenance-timers = lib.mkIf (acTimers != [ ]) {
          after = [ "systemd-suspend.service" ];
          description = "Start maintenance timers on AC power and stop them on battery";
          script = ''
            if ${lib.getExe' pkgs.systemd "systemd-ac-power"}; then
              exec ${lib.getExe' pkgs.systemd "systemctl"} start --no-block ${lib.escapeShellArgs acTimers}
            else
              exec ${lib.getExe' pkgs.systemd "systemctl"} stop --no-block ${lib.escapeShellArgs acTimers}
            fi
          '';
          serviceConfig.Type = "oneshot";
          wantedBy = [ "suspend.target" ];
        };
        # Start tuned-ppd alongside multi-user services so z13helperd finds it ready at boot.
        tuned-ppd.wantedBy = [ "multi-user.target" ];
      }
    ];
    timers = acUnitConditions;
  };
}
