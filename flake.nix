# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{
  description = "KoolDots -- NixOS-Hyprland";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    home-manager.url = "github:nix-community/home-manager/master";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    nixvim = {
      url = "github:nix-community/nixvim/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    #  To build from source, not recommended
    # hyprland = {
    #   url = "git+https://github.com/hyprwm/Hyprland?submodules=1";
    #   inputs.nixpkgs.follows = "nixpkgs";
    # };

    alejandra.url = "github:kamadorueda/alejandra";

    # Goodix 27c6:5e0a fingerprint driver (mine)
    goodix.url = "github:jitendradara12/goodix-5e0a";

    goodix.inputs.nixpkgs.follows = "nixpkgs";

    # Replacement for SWWW - which is archived
    awww.url = "git+https://codeberg.org/LGFae/awww";

    antigravity-cli-repo = {
      url = "github:Hy4ri/antigravity-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    antigravity-nix = {
      url = "github:jacopone/antigravity-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    waybar = {
      url = "github:alexays/waybar";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    ags = {
      type = "github";
      owner = "aylur";
      repo = "ags";
      ref = "v1";
    };

    catppuccin = {
      url = "github:catppuccin/nix";
      # Do NOT follow our nixpkgs: catppuccin.cachix.org only contains builds
      # made against catppuccin's own pinned nixpkgs. Following ours changes
      # the whiskers/theme derivations and forces a from-source Rust build
      # (whiskers) on every nixpkgs bump.
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      # Do NOT follow our nixpkgs so builds hit https://cache.numtide.com.
    };

    hyprmod-src = {
      url = "github:BlueManCZ/hyprmod";
      flake = false;
    };
  };

  outputs =
    inputs@{
      self,
      nixpkgs,
      ags,
      alejandra,
      hyprmod-src,
      ...
    }:
    let
      system = "x86_64-linux";

      # Dynamically import local settings if they exist to keep upstream merges clean
      localSettings =
        if builtins.pathExists ./local.nix then
          import ./local.nix
        else
          {
            host = "jak-hl";
            username = "dwilliams";
          };

      host = localSettings.host;
      username = localSettings.username;

      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
        };
      };
      waybarWeatherPkg =
        if builtins.pathExists ./pkgs/waybar-weather.nix then
          pkgs.callPackage ./pkgs/waybar-weather.nix { }
        else
          null;
      hyprlandBindings =
        if builtins.pathExists ./pkgs/hyprland-python-bindings.nix then
          pkgs.callPackage ./pkgs/hyprland-python-bindings.nix { }
        else
          null;
      hyprmodPkg =
        if builtins.pathExists ./pkgs/hyprmod.nix then
          pkgs.callPackage ./pkgs/hyprmod.nix {
            hyprmodSrc = hyprmod-src;
            inherit hyprlandBindings;
          }
        else
          null;
      opencode2Pkg = inputs.llm-agents.packages.${system}.opencode2;
      opencodePkg =
        pkgs.runCommand "opencode-${opencode2Pkg.version}"
          {
            meta = opencode2Pkg.meta // {
              mainProgram = "opencode";
            };
          }
          ''
            mkdir -p $out/bin
            ln -s ${opencode2Pkg}/bin/opencode2 $out/bin/opencode
          '';
    in
    {
      packages.${system} = pkgs.lib.filterAttrs (_: v: v != null) {
        waybar-weather = waybarWeatherPkg;
        hyprmod = hyprmodPkg;
        opencode = opencodePkg;
      };
      nixosConfigurations = {
        "${host}" = nixpkgs.lib.nixosSystem rec {
          specialArgs = {
            inherit system;
            inherit inputs;
            inherit username;
            inherit host;
            customPkgs = { inherit hyprmodPkg opencodePkg; };
          };
          modules = [
            ./hosts/${host}/config.nix
            # inputs.distro-grub-themes.nixosModules.${system}.default
            ./modules/overlays.nix # nixpkgs overlays (CMake policy fixes)
            ./modules/packages.nix # Software packages
            # Allow broken packages (temporary fix for broken CUDA in nixos-unstable)
            { nixpkgs.config.allowBroken = true; }
            ./modules/fonts.nix # Fonts packages
            ./modules/portals.nix # portal
            ./modules/theme.nix # Set dark theme
            ./modules/ly.nix # ly greater with matrix animation
            ./modules/nh.nix # nix helper
            inputs.catppuccin.nixosModules.catppuccin
            ./modules/goodix/default.nix
            # Integrate Home Manager as a NixOS module
            inputs.home-manager.nixosModules.home-manager
            {
              home-manager.useGlobalPkgs = true;
              home-manager.useUserPackages = true;
              home-manager.backupCommand = toString (pkgs.writeShellScript "home-manager-backup" ''
                exec ${pkgs.coreutils}/bin/mv --backup=numbered -- "$1" "$1.hm-bak"
              '');

              # Ensure HM modules can access flake inputs (e.g., inputs.nixvim)
              home-manager.extraSpecialArgs = {
                inherit
                  inputs
                  system
                  username
                  host
                  ;
              };

              home-manager.users.${username} = {
                home.username = username;
                home.homeDirectory = "/home/${username}";
                home.stateVersion = "24.05";

                # Import your copied HM modules, plus host-specific configurations if they exist
                imports = [
                  ./modules/home/default.nix
                ]
                ++ (if builtins.pathExists ./hosts/${host}/home.nix then [ ./hosts/${host}/home.nix ] else [ ]);
              };
            }
          ];
        };
      };
      # Code formatter
      formatter.x86_64-linux = alejandra.packages.x86_64-linux.default;
    };
}
