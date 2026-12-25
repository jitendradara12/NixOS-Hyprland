{ pkgs, ... }:
{
  fonts = {
    packages = with pkgs; [
      # Generic sans/mono fallback for GTK/Qt apps and Hyprland
      dejavu_fonts

      # Primary UI/terminal Nerd Font (waybar, rofi, hyprlock, swaync, kitty)
      nerd-fonts.jetbrains-mono

      # Emoji and CJK fallbacks
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
    ];
  };
}
