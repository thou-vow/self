{
  inputs,
  lib,
  ...
}: {
  flake.nixosModules.u = {
    inputs',
    pkgs,
    system,
    ...
  }: {
    boot = {
      extraModprobeConfig = ''
        options snd_hda_intel power_save=0
        options zfs \
          zfs_arc_min=268435456 \
          zfs_arc_max=536870912 \
          zfs_dirty_data_max=268435456 \
          zfs_txg_timeout=30 \
          zfs_vdev_async_write_min_active=1 \
          zfs_vdev_async_write_max_active=1 \
          zfs_vdev_read_gap_limit=524288 \
          zfs_vdev_scrub_max_active=1
      '';

      kernel.sysctl = {
        "vm.dirty_background_bytes" = 67108864;
        "vm.dirty_bytes" = 268435456;
        "vm.swappiness" = 150;
        "vm.vfs_cache_pressure" = 50;
        "vm.watermark_scale_factor" = 50;
      };

      kernelModules = ["ntsync"];

      kernelPackages =
        inputs.linux-cachyos-lto-v3-nix.inputs.chaotic-nyx.legacyPackages.${system}.linuxPackages_cachyos-lto.extend
        (_: _: {
          inherit (inputs'.linux-cachyos-lto-v3-nix.packages) kernel zfs_cachyos;
        });

      kernelParams = [
        "8250.nr_uarts=0"
        "mitigations=off"
        "nowatchdog"
        "pcie_aspm.policy=performance"

        # Enabled by default in CachyOS kernel, but I'd rather use zram.
        "zswap.enabled=0"
      ];

      zfs.package = inputs.linux-cachyos-lto-v3-nix.inputs.chaotic-nyx.legacyPackages.${system}.zfs_cachyos;
    };

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
      extraPackages = with pkgs; [
        intel-media-driver
      ];
      extraPackages32 = with pkgs.pkgsi686Linux; [
        intel-media-driver
      ];
      package = inputs'.nix-packages.packages.mesa-attuned;
    };

    networking.wireless.iwd.settings.DriverQuirks.PowerSaveDisable = "ath9k";

    nix = {
      daemonCPUSchedPolicy = "idle";
      daemonIOSchedClass = "idle";

      settings = {
        max-substitution-jobs = 2;
        tarball-ttl = 604800;
      };
    };

    powerManagement.resumeCommands = ''
      udevadm trigger --subsystem-match=block --property-match=DEVTYPE=disk
    '';

    services = {
      journald.settings.Journal.SystemMaxUse = "20M";
      udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="scsi_host", KERNEL=="host*", \
          ATTR{link_power_management_supported}=="1", \
          ATTR{link_power_management_policy}=="*", \
          ATTR{link_power_management_policy}="max_performance"

        ACTION=="add|change", KERNEL=="sd[a-z]", ATTR{queue/rotational}=="1", \
          ENV{ID_BUS}=="ata", ATTR{queue/scheduler}="bfq", \
          RUN+="${lib.getExe pkgs.hdparm} -B 254 -S 0 /dev/%k"
      '';
    };

    systemd = {
      network.wait-online.enable = false;
      oomd.enable = false;

      tmpfiles.rules = [
        "w /sys/kernel/mm/transparent_hugepage/khugepaged/max_ptes_none - - - - 409"
      ];
    };
  };
}
