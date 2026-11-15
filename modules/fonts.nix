# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{ pkgs, ... }:
{
  fonts = {
    packages = with pkgs; [
      # Generic sans/mono fallback for GTK/Qt apps and Hyprland itself
      dejavu_fonts

      # Used by waybar, rofi, hyprlock, swaync and AGS
      nerd-fonts.jetbrains-mono

      # kitty font (FantasqueSansM Nerd Font Mono)
      nerd-fonts.fantasque-sans-mono

      # hyprlock clock font
      victor-mono

      # Unicode/emoji/CJK fallbacks
      noto-fonts
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-monochrome-emoji
    ];
  };
}
