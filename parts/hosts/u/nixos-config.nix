{
  inputs,
  lib,
  self,
  withSystem,
  ...
}: {
  flake.nixosConfigurations.u =
    self.lib.nixosSystem {
      inherit (withSystem "x86_64-linux" (args: args)) pkgs;
      useHomeManager = true;
    } {
      modules = [
        self.nixosModules.u
        ({pkgs, ...}: {
          home-manager = {
            backupCommand = "${pkgs.trash-cli}/bin/trash";
            useGlobalPkgs = true;
            useUserPackages = true;
            verbose = true;
          };
        })
      ];

      specialArgs.driveId = "0x50014ee6b2ede306";
    };

  flake.nixosModules.u = {
    config,
    inputs',
    pkgs,
    self',
    ...
  }: {
    imports =
      (with self.nixosModules; [
        style

        nh
        waydroid
      ])
      ++ [
        inputs.aagl-gtk-on-nix.nixosModules.default
      ];

    boot.kernel.sysctl = {
      "net.ipv4.ip_unprivileged_port_start" = 80;
    };

    console.useXkbConfig = true;

    environment = {
      etc = lib.mkMerge [
        (lib.mapAttrs' (k: v: {
            name = "inputs/${k}";
            value.source = v;
          })
          inputs)
        {
          self.source = self;
        }
      ];

      pathsToLink = ["/share/xdg-desktop-portal"];

      sessionVariables = {
        NIXPKGS_ALLOW_UNFREE = "1";
        PERSIST = "/persist";
      };

      systemPackages =
        [
          inputs'.nix-packages.packages.tack
        ]
        ++ (with pkgs; [
          android-tools
          brightnessctl
          btop
          busybox
          cabextract
          cachix
          cifs-utils
          cpuid
          curl
          ddrescue
          dmidecode
          dnsutils
          fastfetch
          fd
          ffmpeg
          fio
          git
          gomi
          hdparm
          intel-gpu-tools
          inxi
          iotop
          jq
          keyd
          libva-utils
          lm_sensors
          lshw
          lsof
          mesa-demos
          ncdu
          ntfs3g
          p7zip
          pciutils
          rclone
          ripgrep
          ripgrep-all
          samba
          smartmontools
          strace
          sysstat
          tree
          unrar
          unzip
          usbutils
          util-linux
          vulkan-tools
          wev
          wget
          zip
        ])
        ++ (with self'.packages; [
          steam-run
        ]);
    };

    hardware = {
      enableRedistributableFirmware = true;
      bluetooth.enable = true;
      cpu.intel.updateMicrocode = true;
    };

    i18n = {
      defaultLocale = "en_US.UTF-8";
      extraLocaleSettings = {
        LC_ADDRESS = "pt_BR.UTF-8";
        LC_IDENTIFICATION = "pt_BR.UTF-8";
        LC_MEASUREMENT = "pt_BR.UTF-8";
        LC_MONETARY = "pt_BR.UTF-8";
        LC_NAME = "pt_BR.UTF-8";
        LC_NUMERIC = "pt_BR.UTF-8";
        LC_PAPER = "pt_BR.UTF-8";
        LC_TELEPHONE = "pt_BR.UTF-8";
        LC_TIME = "pt_BR.UTF-8";
      };
    };

    networking = {
      dhcpcd.enable = false;
      firewall = {
        allowedUDPPorts = [config.services.tailscale.port];
        extraForwardRules = ''
          iifname "incusbr0" accept
          oifname "incusbr0" ct state established,related accept
        '';
        interfaces.incusbr0 = {
          allowedTCPPorts = [53 67];
          allowedUDPPorts = [53 67];
        };
        trustedInterfaces = ["incusbr0"];
      };
      hostName = "u";
      nftables.enable = true;
      useNetworkd = true;
      wireless.iwd = {
        enable = true;
        settings = {
          General.EnableNetworkConfiguration = true;
          Settings.AutoConnect = true;
        };
      };
    };

    programs = {
      appimage = {
        enable = true;
        binfmt = true;
      };
      dconf.enable = true;
      gpu-screen-recorder = {
        enable = true;
        ui.enable = true;
      };
      honkers-railway-launcher.enable = true;
    };

    security = {
      rtkit.enable = true;
      polkit.enable = true;
      sudo.extraConfig = ''
        Defaults pwfeedback
        Defaults insults
        Defaults timestamp_timeout=60
      '';
    };

    services = {
      crossmacro = {
        enable = true;
        users = ["thou"];
      };
      gvfs.enable = true;
      keyd = {
        enable = true;
        keyboards.default = {
          ids = ["*" "m:10c4:0005:0e62ec36"];
          settings = {
            main.capslock = "overload(middle, escape)";
            middle = {
              leftmouse = "scrollup";
              rightmouse = "scrolldown";
              tab = "middlemouse";
            };
          };
        };
      };
      lvm.enable = false;
      openssh.enable = true;
      pipewire = {
        enable = true;
        alsa = {
          enable = true;
          support32Bit = true;
        };
        pulse.enable = true;
      };
      power-profiles-daemon.enable = true;
      pulseaudio.enable = false;
      upower.enable = true;
      xserver.xkb.layout = "br";
    };

    system.stateVersion = "26.11";

    systemd = {
      network.networks = {
        "10-wired" = {
          matchConfig = {
            Type = "ether";
            Kind = "!*";
          };
          networkConfig.DHCP = "yes";
        };
        "10-incusbr0" = {
          matchConfig.Name = "incusbr0";
          linkConfig.Unmanaged = true;
        };
      };
      services = {
        crossmacro.wantedBy = lib.mkForce [];
        "user@".serviceConfig.Delegate = lib.mkDefault [
          "cpu"
          "cpuset"
          "io"
          "memory"
          "pids"
        ];
      };
    };

    time = {
      hardwareClockInLocalTime = true;
      timeZone = "America/Sao_Paulo";
    };

    users.users = {
      root.password = "123";
      thou = {
        uid = 1000;
        description = "thou";
        extraGroups = ["incus-admin" "networkmanager" "wheel"];
        isNormalUser = true;
        linger = true;
        password = "123";
        shell = lib.getExe pkgs.zsh;
        subGidRanges = [
          {
            startGid = 100000;
            count = 65536;
          }
        ];
        subUidRanges = [
          {
            startUid = 100000;
            count = 65536;
          }
        ];
      };
    };

    virtualisation = {
      incus = {
        enable = true;
        preseed = {
          networks = [
            {
              name = "incusbr0";
              type = "bridge";
              config."raw.dnsmasq" = "server=1.1.1.1";
            }
          ];
          storage_pools = [
            {
              name = "default";
              driver = "dir";
            }
          ];
          profiles = [
            {
              # Post-rebuild initial imperative setup:
              # 1. Launch container:
              #    incus launch images:ubuntu/26.04 ubuntu
              #
              # 2. Mirror host user, group, sudo, and password hash:
              #    hash=$(sudo awk -F: '$1 == "thou" {print $2}' /etc/shadow)
              #    incus exec ubuntu -- usermod -l thou -d /home/thou -m ubuntu
              #    incus exec ubuntu -- groupmod -n thou ubuntu
              #    incus exec ubuntu -- usermod -aG sudo -p "$hash" thou
              #
              # 3. Persist display vars for login shells (`su -l thou`):
              #    incus exec ubuntu -- sh -c 'echo "WAYLAND_DISPLAY=/mnt/wayland-0" >> /etc/environment'
              #    incus exec ubuntu -- sh -c 'echo "DISPLAY=:0" >> /etc/environment'              #
              #
              # 4. Keep /tmp across reboots (this also prevents /tmp/.X11-unix from hiding):
              #    incus exec ubuntu -- systemctl mask tmp.mount
              name = "default";
              config = {
                "environment.WAYLAND_DISPLAY" = "/mnt/wayland-0";
                "environment.DISPLAY" = ":0";
              };
              devices = {
                eth0 = {
                  type = "nic";
                  network = "incusbr0";
                };
                gpu = {
                  type = "gpu";
                  uid = "1000";
                  gid = "1000";
                };
                persist = {
                  type = "disk";
                  source = "/persist";
                  path = "/persist";
                  shift = "true";
                };
                root = {
                  type = "disk";
                  path = "/";
                  pool = "default";
                };
                wayland = {
                  type = "proxy";
                  connect = "unix:/run/user/1000/wayland-0";
                  listen = "unix:/mnt/wayland-0";
                  bind = "container";
                  uid = "1000";
                  gid = "1000";
                  "security.uid" = "1000";
                  "security.gid" = "1000";
                };
                x11 = {
                  type = "proxy";
                  connect = "unix:/tmp/.X11-unix/X0";
                  listen = "unix:/tmp/.X11-unix/X0";
                  bind = "container";
                  uid = "1000";
                  gid = "1000";
                  "security.uid" = "1000";
                  "security.gid" = "1000";
                };
              };
            }
          ];
        };
      };
      waydroid.package = pkgs.waydroid-nftables;
    };
  };
}
