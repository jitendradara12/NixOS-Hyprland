{
  pkgs,
  username,
  ...
}:
{
  programs.nh = {
    enable = true;
    clean = {
      enable = true;
      extraArgs = "--keep-since 7d --keep 3";
    };
    flake = "/home/${username}/NixOS-Hyprland";
  };

  environment.systemPackages = with pkgs; [
    nix-output-monitor
    nvd
  ];
}
