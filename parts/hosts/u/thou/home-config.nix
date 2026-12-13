{
  inputs,
  lib,
  self,
  ...
}: {
  flake.nixosModules.u = _: {
    home-manager.users.thou = self.homeModules."thou@u";
  };

  flake.homeModules."thou@u" = {
    config,
    inputs',
    osConfig,
    pkgs,
    self',
    ...
  }: {
    imports =
      (with self.homeModules; [
        dev
        secrets
        style

        atuin
        helix
        kitty
        luciole
        noctalia
        podman
        prismlauncher
        starship
        umbriel
        zoxide
        zsh
      ])
      ++ [
        "${inputs.nix-index-database}/home-manager-module.nix"
      ];

    self = {
      base = {inherit (osConfig.self.base) flakePath;};
      dev = {
        nix.packages = with pkgs; [
          alejandra
          statix
        ];
        python.packages = with pkgs; [
          basedpyright
          python3
          ruff
          uv
        ];
        rust.packages = with pkgs; [
          cargo
          clang
          clippy
          rustc
          rustfmt
          rustup
        ];
        typst.packages = with pkgs; [
          tinymist
          typst
        ];
      };
    };

    fonts.fontconfig = {
      enable = true;
      defaultFonts = {
        emoji = ["Noto Color Emoji"];
        monospace = ["VictorMono Nerd Font Mono"];
        sansSerif = ["Noto Sans"];
        serif = ["Noto Serif"];
      };
    };

    gtk = {
      enable = true;
      colorScheme = "dark";
    };

    home = {
      file = let
        protonPackages = with inputs'.nix-packages.packages; {
          "DW-Proton" = dwproton.steamcompattool;
          "Proton-CachyOS-v3" = proton-cachyos-v3.steamcompattool;
          "Proton-GE" = proton-ge.steamcompattool;
          "Proton-Wineland-v3" = proton-wineland-v3.steamcompattool;
        };
      in
        lib.mkMerge (lib.mapAttrsToList (name: value: {
            ".local/share/Steam/compatibilitytools.d/${name}".source = "${value}";
          })
          protonPackages
          ++ []);

      packages =
        [
          self'.packages.faugus-launcher
        ]
        ++ (with pkgs; [
          azahar
          bc
          cemu
          dolphin-emu
          geminicommit
          gpu-screen-recorder-gtk
          imagemagick
          krita
          liberation_ttf
          libreoffice
          llama-cpp-vulkan
          mangohud
          melonds
          mgba
          nerd-fonts.victor-mono
          noto-fonts
          noto-fonts-cjk-sans
          noto-fonts-cjk-serif
          noto-fonts-color-emoji
          pcsx2
          poppins
          python314Packages.huggingface-hub
          qbittorrent
          rclone
          ripgrep
          rust-script
          termdown
          uv
          vlc
          yj
          yt-dlp
          zathura

          corefonts
        ])
        ++ (with inputs'.nix-packages.packages; [
          mocktail
        ]);

      sessionPath = [
        "$HOME/.cargo/bin"
        "$HOME/.local/bin"
      ];

      sessionVariables = {
        BROWSER = "brave";
        EDITOR = "hx";
        EXPLORER = "luciole";
        LAUNCHER = "noctalia msg panel-toggle launcher";
        TERMINAL = "kitty";
        VISUAL = "hx";

        GEMINI_API_KEY = "$(cat ${config.age.secrets.GEMINI_API_KEY.path})";
        PERSIST_HOME = osConfig.environment.sessionVariables.PERSIST + config.home.homeDirectory;
      };

      stateVersion = osConfig.system.stateVersion;
    };

    programs = {
      bash.enable = true;
      brave = {
        enable = true;
        commandLineArgs = [
          "--disable-features=IPH_GMCSaveVideoFrame"
          "--enable-low-end-device-mode"
        ];
      };
      direnv = {
        enable = true;
        nix-direnv.enable = true;
        silent = true;
      };
      git = {
        enable = true;
        settings.user = {
          email = "thou.vow.etoile@gmail.com";
          name = "thou-vow";
        };
      };
      nix-index.package = (import inputs.nix-index-database {inherit pkgs;}).nix-index-with-small-db;
      nix-index-database.comma.enable = true;
      ssh = {
        enable = true;
        settings = {
          "a-github.com" = {
            IdentityFile = "${config.home.homeDirectory}/.ssh/id_ed25519_a";
            User = "git";
          };
          "v-github.com" = {
            IdentityFile = "${config.home.homeDirectory}/.ssh/id_ed25519_v";
            User = "git";
          };
        };
      };
      yazi.enable = true;
    };

    systemd.user.startServices = "sd-switch";

    xdg = {
      enable = true;
      mimeApps = {
        enable = true;
        defaultApplicationPackages = [
          config.programs.helix.package
          config.programs.brave.finalPackage
          config.programs.luciole.package
        ];
      };
      terminal-exec.settings.default = ["kitty.desktop"];
    };
  };
}
