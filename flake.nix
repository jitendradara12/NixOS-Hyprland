{
  description = "NixOS-Hyprland (sastapc)";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Goodix 27c6:5e0a fingerprint driver
    goodix = {
      url = "github:jitendradara12/goodix-5e0a";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Ardia browser (official prebuilt Linux tarball flake)
    ardia = {
      url = "github:ardia-browser/ardia";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    llm-agents = {
      url = "github:numtide/llm-agents.nix";
      # Keep unfollowed so builds hit https://cache.numtide.com.
    };

    catppuccin = {
      url = "github:catppuccin/nix";
      # Keep unfollowed so GRUB/SDDM/Plymouth/TTY themes hit https://catppuccin.cachix.org.
    };
  };

  outputs =
    inputs@{
      nixpkgs,
      ...
    }:
    let
      system = "x86_64-linux";
      host = "sastapc";
      username = "sastauser";
    in
    {
      nixosConfigurations.${host} = nixpkgs.lib.nixosSystem {
        inherit system;
        specialArgs = {
          inherit
            inputs
            system
            username
            host
            ;
        };
        modules = [
          ./hosts/${host}/config.nix
          ./modules/packages.nix
          ./modules/fonts.nix
          ./modules/portals.nix
          ./modules/theme.nix
          ./modules/nh.nix
          ./modules/goodix/default.nix
          inputs.catppuccin.nixosModules.catppuccin
          inputs.home-manager.nixosModules.home-manager
          (
            { pkgs, ... }:
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupCommand = toString (
                  pkgs.writeShellScript "home-manager-backup" ''
                    exec ${pkgs.coreutils}/bin/mv --backup=numbered -- "$1" "$1.hm-bak"
                  ''
                );
                extraSpecialArgs = {
                  inherit
                    inputs
                    system
                    username
                    host
                    ;
                };
                users.${username} = {
                  home.username = username;
                  home.homeDirectory = "/home/${username}";
                  imports = [
                    ./modules/home/default.nix
                    ./hosts/${host}/home.nix
                  ];
                };
              };
            }
          )
        ];
      };

      formatter.${system} = nixpkgs.legacyPackages.${system}.alejandra;
    };
}
