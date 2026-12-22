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
          # extraBin = {
          #   btrfs = "${pkgs.btrfs-progs}/bin/btrfs";
          #   date = "${pkgs.coreutils}/bin/date";
          #   mkdir = "${pkgs.coreutils}/bin/mkdir";
          #   mv = "${pkgs.coreutils}/bin/mv";
          #   stat = "${pkgs.coreutils}/bin/stat";
          # };

          # services.root-rolling = {
          #   description = "Archiving current / and creating a fresh one";

          #   after = ["initrd-root-device.target" "local-fs-pre.target"];
          #   before = ["initrd.target" "sysroot.mount"];
          #   requiredBy = ["initrd.target"];
          #   requires = ["initrd-root-device.target"];

          #   script = ''
          #     mkdir /btrfs
          #     mount -o commit=60,compress=zstd:3,noatime ${config.fileSystems."/".device} /btrfs

          #     if [[ ! -e "/btrfs/@/.skip-archive" ]]; then
          #       if [[ -e "/btrfs/@" ]]; then
          #         mkdir -p /btrfs/archive
          #         timestamp=$(date '+%d %b %Y %H:%M:%S' --date="@$(stat -c %Y "/btrfs/@")")
          #         mv "/btrfs/@" "/btrfs/archive/@ $timestamp"
          #       fi

          #       btrfs subvolume create "/btrfs/@"
          #     fi

          #     umount /btrfs
          #   '';

          #   serviceConfig.Type = "oneshot";
          #   unitConfig.DefaultDependencies = false;
          # };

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
        timeout = 3;
      };

      supportedFilesystems.zfs = true;
    };

    fileSystems = {
      ${config.boot.loader.efi.efiSysMountPoint} = {
        device = "/dev/disk/by-id/wwn-${driveId}-part7";
        fsType = "vfat";
        options = ["fmask=0077" "dmask=0077"];
      };
      "/" = {
        device = "zroot/local/slash";
        fsType = "zfs";
      };
      "/carry" = {
        device = "zroot/local/carry";
        fsType = "zfs";
      };
      "/carry-1m" = {
        device = "zroot/local/carry-1m";
        fsType = "zfs";
      };
      "/nix/store" = {
        device = "zroot/local/nix/store";
        fsType = "zfs";
      };
      "/nix/var" = {
        device = "zroot/local/nix/var";
        fsType = "zfs";
      };
      "/persist" = {
        device = "zroot/safe/persist";
        fsType = "zfs";
        neededForBoot = true;
      };
      "/persist-1m" = {
        device = "zroot/safe/persist-1m";
        fsType = "zfs";
      };
    };

    preservation = {
      enable = true;
      preserveAt = {
        "/carry" = {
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
              ".cargo"
              ".local/share/honkers-railway-launcher"
            ];
          };
        };

        "/carry-1m" = {
          users.thou.directories = [
            ".cache/huggingface"
            ".local/share/honkers-railway-launcher"
          ];
        };

        "/persist" = {
          directories = [
            "/srv"
            "/var/lib/flatpak"
            "/var/lib/iwd"
            "/var/lib/machines"
            "/var/lib/portables"
            "/var/lib/waydroid"
            "/var/log"
            {
              directory = config.self.base.flakePath;
              user = "thou";
            }
            {
              directory = "/var/lib/nixos";
              inInitrd = true;
            }
          ];
          files = [
            {
              file = "/etc/machine-id";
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
                ".config/BraveSoftware"
                ".config/Cemu"
                ".config/discord"
                ".config/PCSX2"
                ".local/bin"
                ".local/share/atuin"
                ".local/share/containers"
                ".local/share/direnv"
                ".local/share/helix"
                ".local/share/mocktail"
                ".local/share/nix"
                ".local/share/PrismLauncher"
                ".local/share/qBittorrent"
                ".local/share/Trash"
                ".local/share/uv"
                ".local/share/waydroid"
                ".local/share/zoxide"
                ".local/state/nix"
                ".ssh"
                ".var"
                "Desktop"
                "Documents"
                "Downloads"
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

        "/persist-1m" = {
          users.thou.directories = [
            "Games"
            "Music"
            "Pictures"
            "Videos"
          ];
        };
      };
    };

    systemd.services.systemd-machine-id-commit.unitConfig.ConditionFirstBoot = true;
  };
}
