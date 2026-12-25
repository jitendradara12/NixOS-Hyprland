{ ... }:
{
  # Leave settings unset so Hyprland-Dots' full yazi.toml (ratios/openers) isn't overwritten.
  programs.yazi = {
    enable = true;
    enableZshIntegration = true;
    enableBashIntegration = true;
    enableFishIntegration = false;
    shellWrapperName = "yy";
  };
}
