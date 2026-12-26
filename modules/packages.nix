{
  pkgs,
  inputs,
  host,
  username,
  lib,
  ...
}:
let
  system = pkgs.stdenv.hostPlatform.system;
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
  # Wrap prebuilt quickshell with qt5compat so qs-hyprview can import Qt5Compat.GraphicalEffects
  quickshellPkg = pkgs.symlinkJoin {
    name = "quickshell-with-qt5compat-${pkgs.quickshell.version}";
    paths = [ pkgs.quickshell ];
    nativeBuildInputs = [ pkgs.makeWrapper ];
    postBuild = ''
      for bin in qs quickshell; do
        rm "$out/bin/$bin"
        makeWrapper "${pkgs.quickshell}/bin/$bin" "$out/bin/$bin" \
          --prefix NIXPKGS_QT6_QML_IMPORT_PATH : "${pkgs.kdePackages.qt5compat}/${pkgs.kdePackages.qtbase.qtQmlPrefix}"
      done
    '';
    meta = pkgs.quickshell.meta;
  };
in
{
  services.power-profiles-daemon.enable = true;
  # programs.hyprlock.enable below forces services.hypridle.enable on, which
  # starts a second hypridle via systemd user scope alongside the
  # Hyprland-Dots exec-once launcher. Keep exec-once as the single launcher.
  services.hypridle.enable = lib.mkForce false;

  programs = {
    hyprland = {
      enable = true;
      withUWSM = true;
      xwayland.enable = true;
    };
    zsh.enable = true;
    firefox.enable = false;
    waybar.enable = false;
    hyprlock.enable = true;
    dconf.enable = true;
    seahorse.enable = true;
    fuse.userAllowOther = true;
    mtr.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    git.enable = true;
    tmux.enable = true;
    nm-applet.indicator = true;
    neovim = {
      enable = true;
      defaultEditor = false;
    };
    kdeconnect.enable = true;
  };

  systemd.user.services.polkit-agent = {
    description = "Polkit authentication agent";
    after = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    wantedBy = [ "default.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent";
      Restart = "on-failure";
      RestartSec = 1;
    };
  };

  environment.systemPackages = with pkgs; [
    # AI / custom flake packages
    inputs.llm-agents.packages.${system}.antigravity-hub
    inputs.llm-agents.packages.${system}.antigravity-cli
    inputs.llm-agents.packages.${system}.codex
    inputs.ardia.packages.${system}.default
    opencodePkg

    # Flake workflow scripts
    (writeShellScriptBin "update" ''
      set -euo pipefail
      flake="''${NH_FLAKE:-/home/${username}/NixOS-Hyprland}"
      exec nh os switch -u -H ${host} "$flake" "$@"
    '')
    (writeShellScriptBin "update-ai" ''
      set -euo pipefail
      flake="''${NH_FLAKE:-/home/${username}/NixOS-Hyprland}"
      nix flake update --flake "$flake" llm-agents ardia
      exec nh os test -H ${host} "$flake" "$@"
    '')
    (writeShellScriptBin "rebuild" ''
      set -euo pipefail
      flake="''${NH_FLAKE:-/home/${username}/NixOS-Hyprland}"
      exec nh os switch -H ${host} "$flake" "$@"
    '')

    # Hyprland / Wayland shell
    awww
    quickshellPkg
    waybar
    hypridle
    hyprpolkitagent
    uwsm
    hyprlang
    hyprshot
    hyprshutdown
    hyprcursor
    hyprland-qt-support
    mesa
    nwg-displays
    nwg-look
    # Upstream waypaper 2.8 leaves __version__ = "2.7" in __main__.py, failing pythonMetadataCheckPhase.
    (waypaper.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + lib.optionalString (old.version == "2.8") ''
          substituteInPlace waypaper/__main__.py \
            --replace-fail '__version__ = "2.7"' '__version__ = "2.8"'
        '';
    }))
    rofi
    swaynotificationcenter
    wlogout
    wallust
    grim
    slurp
    swappy
    cliphist
    wl-clipboard
    wlr-randr
    socat # Needed for Tak0 scripts
    ddcutil # Needed for ExternalBrightness script

    # Audio / Media / Display
    pamixer
    pavucontrol
    pipewire.jack
    pulseaudio # Provides pactl for Toggle-Active-Window-Audio.sh
    playerctl
    easyeffects
    cava
    ffmpeg
    (mpv.override { scripts = [ mpvScripts.mpris ]; })
    vlc
    eog
    sioyek
    guvcview
    v4l-utils
    yt-dlp

    # Desktop apps & theming
    google-chrome
    kitty
    telegram-desktop
    file-roller
    networkmanagerapplet
    kdePackages.qt6ct
    kdePackages.qtwayland
    kdePackages.qtstyleplugin-kvantum
    kdePackages.qtdeclarative
    gsettings-qt
    libappindicator
    libnotify
    yad
    xdg-user-dirs

    # Core CLI utilities
    alejandra
    android-tools
    appimage-run
    bandwhich
    bc
    brightnessctl
    btop
    btrfs-progs # Needed if mounting Fedora Btrfs from NixOS
    clang
    cmatrix
    curl
    cyme
    distrobox
    dysk
    eza
    fastfetch
    fd
    findutils
    gcc
    glib
    gping
    htop
    imagemagick
    inxi
    intel-gpu-tools
    jq
    killall
    lazydocker
    lazygit
    lm_sensors
    lua
    mcat
    ncdu
    nh
    nvtop # Used by WaybarScripts.sh
    openssl # Required by Rainbow borders
    os-prober
    pciutils
    pik
    ripgrep
    rsync
    smartmontools
    tailscale
    trippy
    tuptime
    unrar
    unzip
    uv
    wget
    yazi
  ];
}
