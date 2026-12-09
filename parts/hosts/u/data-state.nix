{
  inputs,
  lib,
  ...
}: {
  flake.nixosModules.u = {
    config,
    driveId,
    pkgs,
    ...
  }: {
    imports = [
      "${inputs.preservation}/module.nix"
    ];

    self.base.flakePath = "/self";

    boot = {
      initrd = {
        kernelModules = [
          "ahci"
          "sd_mod"
          "uas"
          "usb_storage"
          "usbhid"
          "xhci_pci"
        ];

        systemd = {
          extraBin = {
            btrfs = "${pkgs.btrfs-progs}/bin/btrfs";
            date = "${pkgs.coreutils}/bin/date";
            mkdir = "${pkgs.coreutils}/bin/mkdir";
            mv = "${pkgs.coreutils}/bin/mv";
            stat = "${pkgs.coreutils}/bin/stat";
          };

          services.root-rolling = {
            description = "Archiving current / and creating a fresh one";

            after = ["initrd-root-device.target" "local-fs-pre.target"];
            before = ["initrd.target" "sysroot.mount"];
            requiredBy = ["initrd.target"];
            requires = ["initrd-root-device.target"];

            script = ''
              mkdir /btrfs
              mount -o commit=60,compress=zstd:3,noatime ${config.fileSystems."/".device} /btrfs

              if [[ ! -e "/btrfs/@/.skip-archive" ]]; then
                if [[ -e "/btrfs/@" ]]; then
                  mkdir -p /btrfs/archive
                  timestamp=$(date '+%d %b %Y %H:%M:%S' --date="@$(stat -c %Y "/btrfs/@")")
                  mv "/btrfs/@" "/btrfs/archive/@ $timestamp"
                fi

                btrfs subvolume create "/btrfs/@"
              fi

              umount /btrfs
            '';

            serviceConfig.Type = "oneshot";
            unitConfig.DefaultDependencies = false;
          };

          tmpfiles.settings.preservation."/sysroot/persist/etc/machine-id".f.argument = "uninitialized";
        };
      };

      loader = {
        efi.efiSysMountPoint = "/boot";
        limine = {
          enable = true;
          biosDevice = "nodev";
          efiInstallAsRemovable = true;
          efiSupport = true;
          maxGenerations = 5;
        };
        timeout = 15;
      };
    };

    fileSystems = {
      ${config.boot.loader.efi.efiSysMountPoint} = {
        device = "/dev/disk/by-id/wwn-${driveId}-part7";
        fsType = "vfat";
        options = ["fmask=0077" "dmask=0077"];
      };
      "/" = {
        device = "/dev/disk/by-id/wwn-${driveId}-part5";
        fsType = "btrfs";
        options = ["subvol=@" "commit=60" "compress=zstd:3" "noatime"];
      };
      "/cache" = {
        device = "/dev/disk/by-id/wwn-${driveId}-part5";
        fsType = "btrfs";
        options = ["subvol=@cache" "noatime"];
      };
      "/nix" = {
        device = "/dev/disk/by-id/wwn-${driveId}-part5";
        fsType = "btrfs";
        options = ["subvol=@nix" "noatime"];
      };
      "/persist" = {
        device = "/dev/disk/by-id/wwn-${driveId}-part5";
        fsType = "btrfs";
        neededForBoot = true;
        options = ["subvol=@persist" "noatime"];
      };

      "/btrfs" = {
        device = "/dev/disk/by-id/wwn-${driveId}-part5";
        fsType = "btrfs";
        options = ["noatime"];
      };
    };

    preservation = {
      enable = true;
      defaultHow = "symlink";
      preserveAt = {
        "/cache" = {
          directories = [
            {
              directory = "/var/tmp";
              mode = "1777";
            }
          ];
          users = {
            root = {
              home = "/root";
              directories = [".cache/nix"];
            };
            thou.directories = [
              ".cache/BraveSoftware"
              ".cache/huggingface"
              ".cache/mesa_shader_cache"
              ".cache/nix"
              ".local/share/honkers-railway-launcher"
            ];
          };
        };

        "/persist" = {
          directories = [
            {
              directory = config.self.base.flakePath;
              user = "thou";
            }
            {
              directory = "/srv";
              how = "bindmount";
            }
            {
              directory = "/var/lib/flatpak";
              how = "bindmount";
            }
            {
              directory = "/var/lib/iwd";
              how = "bindmount";
            }
            {
              directory = "/var/lib/machines";
              how = "bindmount";
            }
            {
              directory = "/var/lib/nixos";
              how = "bindmount";
              inInitrd = true;
            }
            {
              directory = "/var/lib/portables";
              how = "bindmount";
            }
            {
              directory = "/var/lib/iwd";
              how = "bindmount";
            }
            {
              directory = "/var/lib/waydroid";
              how = "bindmount";
            }
            {
              directory = "/var/log";
              how = "bindmount";
            }
          ];
          files = [
            {
              file = "/etc/machine-id";
              how = "bindmount";
              inInitrd = true;
            }
          ];
          users = {
            root = {
              home = "/root";
              directories = [".local/share/nix"];
            };
            thou = {
              directories = [
                ".cargo"
                ".config/BraveSoftware"
                ".config/Cemu"
                ".config/Code"
                ".config/discord"
                ".config/PCSX2"
                ".local/bin"
                ".local/share/atuin"
                ".local/share/containers"
                ".local/share/direnv"
                ".local/share/flatpak"
                ".local/share/helix"
                ".local/share/lilipod"
                ".local/share/mocktail"
                ".local/share/nix"
                ".local/share/opencode"
                ".local/share/PrismLauncher"
                ".local/share/qBittorrent"
                ".local/share/Trash"
                ".local/share/uv"
                ".local/share/waydroid"
                ".local/share/zoxide"
                ".local/state/nix"
                ".local/state/opencode"
                ".ssh"
                ".var"
                "Desktop"
                "Documents"
                "Downloads"
                "Games"
                "Music"
                "Pictures"
                "Projects"
                "Public"
                "Templates"
                "Videos"
              ];
              files = [
                ".bash_history"
                ".config/zsh/.zsh_history"
                {
                  file = ".env";
                  mode = "0600";
                }
              ];
            };
          };
        };
      };
    };

    services.beesd.filesystems.drive = {
      spec = "/dev/disk/by-id/wwn-${driveId}-part5";
      extraOptions = [
        "--loadavg-target"
        "1.5"
        "--thread-count"
        "2"
        "--throttle-factor"
        "2.0"
      ];
      hashTableSizeMB = 2048;
      verbosity = "crit";
    };

    systemd.services = {
      "beesd@drive".wantedBy = lib.mkForce [];
      systemd-machine-id-commit.unitConfig.ConditionFirstBoot = true;
    };
  };
}
