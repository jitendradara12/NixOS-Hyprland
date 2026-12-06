# ==================================================
#  KoolDots (2026)
#  Project URL: https://github.com/LinuxBeginnings
#  License: GNU GPLv3
#  SPDX-License-Identifier: GPL-3.0-or-later
# ==================================================
{
  pkgs,
  inputs,
  host,
  lib,
  customPkgs ? { },
  ...
}:
let
  waybarPkg = pkgs.waybar;
  # Android SDK pinned to the app's compileSdk (see variables.gradle)
  androidSdk =
    (pkgs.androidenv.composeAndroidPackages {
      platformVersions = [ "36" ];
      buildToolsVersions = [ "36.0.0" ];
      includeEmulator = false;
      includeSystemImages = false;
      # Not needed for this Capacitor app; defaults pull ~1GB of legacy tools + JDK8
      includeCmake = false;
      toolsVersion = null;
    }).androidsdk;
in
{
  services.power-profiles-daemon.enable = true;
  # programs.hyprlock.enable below forces services.hypridle.enable on, which
  # starts a second hypridle via systemd user scope alongside the
  # Hyprland-Dots exec-once launcher. Force it off; exec-once stays the
  # single launcher (hypridle binary itself remains in systemPackages).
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
  };
  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.android_sdk.accept_license = true;

  systemd.user.services.polkit-agent =
    let
      polkitAgentScript = pkgs.writeShellScript "polkit-agent" ''
        if [ -x "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent" ]; then
          exec "${pkgs.hyprpolkitagent}/libexec/hyprpolkitagent"
        elif [ -x "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1" ]; then
          exec "${pkgs.kdePackages.polkit-kde-agent-1}/libexec/polkit-kde-authentication-agent-1"
        elif [ -x "${pkgs.mate-polkit}/libexec/polkit-mate-authentication-agent-1" ]; then
          exec "${pkgs.mate-polkit}/libexec/polkit-mate-authentication-agent-1"
        fi
        echo "No supported polkit agent found." >&2
        exit 1
      '';
    in
    {
      description = "Polkit authentication agent";
      after = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      wantedBy = [ "default.target" ];
      serviceConfig = {
        ExecStart = polkitAgentScript;
        Restart = "on-failure";
        RestartSec = 1;
      };
    };

  environment.systemPackages = with pkgs; [
    inputs.awww.packages.${pkgs.stdenv.hostPlatform.system}.awww

    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-hub
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.antigravity-cli
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.codex
    # inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.chatgpt
    # Override providerPackages so it doesn't pull unused claude-code/cursor-agent/grok/opencode v1;
    # codex and opencode are already in system PATH.
    (inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.t3code.override {
      providerPackages = [ ];
    }).desktop

    # inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code

    telegram-desktop

    waybarPkg
    #waybar
    alejandra
    nixfmt
    nixfmt-tree
    onefetch
    atop
    go # needed for waybar-weather compile

    # Update flake script
    (pkgs.writeShellScriptBin "update" ''
      cd ~/NixOS-Hyprland
      nh os switch -u -H ${host} .
    '')

    # Rebuild flake script
    (pkgs.writeShellScriptBin "rebuild" ''
      cd ~/NixOS-Hyprland
      nh os switch -H ${host} .
    '')

    # clean up old generations
    (writeShellScriptBin "ncg" ''
      nix-collect-garbage --delete-old && sudo nix-collect-garbage -d && sudo /run/current-system/bin/switch-to-configuration boot
    '')

    # Hyprland Stuff
    hypridle
    hyprpolkitagent
    #pyprland
    uwsm
    hyprlang
    hyprshot
    hyprshutdown
    hyprcursor
    mesa
    nwg-displays
    nwg-look
    waypaper
    #waybar   # disabled trying source build for lua and other issues
    # waybar-weather
    hyprland-qt-support # for hyprland-qt-support
    # customPkgs.hyprmodPkg  # TODO: package hyprland-config, hyprland-monitors, hyprland-schema, hyprland-socket, hyprland-state on PyPI or as local overlays
    socat # Needed for Tak0 scripts
    ddcutil # Needed for ExternalBrightness script

    # Apps
    power-profiles-daemon
    appimage-run
    bc
    brightnessctl
    # To enable GPU load monitoring in btop
    # (btop.override {
    #   cudaSupport = true;
    #   rocmSupport = true;
    # })
    btop
    bottom
    baobab
    btrfs-progs
    cmatrix
    distrobox
    dua
    duf
    cava
    cargo
    clang
    cmake
    cliphist
    cpufrequtils
    curl
    dysk
    eog
    easyeffects
    eza
    findutils
    figlet
    ffmpeg
    fd
    feh
    file-roller
    gcc
    git
    glib # for gsettings to work

    #pdf viewer
    sioyek
    google-chrome
    google-cloud-sdk
    gnome-system-monitor
    gsettings-qt
    fastfetch
    jq
    gcc
    # gearlever # manage appimages
    git
    gnumake
    grim
    grimblast
    inxi
    imagemagick
    killall
    kdePackages.qt6ct
    kdePackages.qtwayland
    kdePackages.qtstyleplugin-kvantum # kvantum
    kdePackages.qtdeclarative
    lazydocker
    lazygit
    libappindicator
    libnotify
    libsForQt5.qtstyleplugin-kvantum # kvantum
    libsForQt5.qt5ct
    qt5.qtdeclarative
    qt5.qtquickcontrols2
    (mpv.override { scripts = [ mpvScripts.mpris ]; }) # with tray
    nvtop
    openssl # required by Rainbow borders
    pciutils
    intel-gpu-tools # For monitoring Intel Iris Xe GPU
    networkmanagerapplet
    pamixer
    pavucontrol
    pipewire.jack # pw-jack wrapper
    pulseaudio
    playerctl
    rsync
    #polkit
    # polkit_gnome
    kdePackages.polkit-kde-agent-1
    mate-polkit
    # qt6ct
    #qt6.qtwayland
    #qt6Packages.qtstyleplugin-kvantum # kvantum
    rofi
    slurp
    swappy
    # serie #git cli tool moving to host pkgs
    swaynotificationcenter
    awww
    unzip
    wallust
    wdisplays
    wl-clipboard
    wlr-randr
    wlogout
    wget
    xarchiver
    yad
    yazi
    xdg-user-dirs # needed for copy.sh
    yt-dlp

    (inputs.ags.packages.${pkgs.stdenv.hostPlatform.system}.default)

    # Utils
    ctop # container top
    erdtree # great tree util run: erd
    frogmouth # cli markdown renderer A
    (lstr.overrideAttrs (old: {
      buildInputs = (old.buildInputs or [ ]) ++ [
        libgit2
        zlib
      ];
    })) # another tree util
    lolcat
    lsd # ls replacement util
    macchina # fetch tool
    (mcat.override {
      mcat-unwrapped = mcat-unwrapped.overrideAttrs {
        dontCargoUseSystemLibs = true;
      };
    }) # show images in terminal
    mdcat # Markdown tool
    parallel-disk-usage # fast disk space tool run: pdu
    pik # Interactive process killer
    oh-my-posh
    ncdu # disk usage tool
    ncftp
    netop # network mon tool run: sudo netop
    ripgrep
    socat
    starship
    timeshift # snapshot / rsync util
    trippy # trace tool like mtr  run  sudo trip host/IP
    tldr
    tuptime # better uptime tool
    ugrep
    unrar
    v4l-utils
    #obs-studio   # move to host pkgs
    zoxide

    # CLI tools
    customPkgs.opencodePkg
    os-prober

    # Hardware related
    atop # monitoring tool
    bandwhich # network monitor run with sudo
    # caligula # burn ISOs at cli FAST
    # cpufetch
    # cpuid
    # cpu-x
    cyme # list USB devices - very handy
    gdu # Disk usage
    glances # system monitor tool
    gping # Graphical ping tool
    htop # system monitor tool
    # hyfetch
    ipfetch
    pfetch
    smartmontools
    lm_sensors
    mission-center

    # Development related
    lua
    lua55Packages.luacheck
    luarocks
    lua-language-server
    stylua
    nh
    jdk21
    androidSdk
    android-tools # adb / fastboot

    # Internet
    #  discord  # Move to host pkgs

    # Virtualization
    virt-viewer
    libvirt

    # Video
    vlc

    # Terminals
    kitty

    #zed (just for ai)
    # zed #this is not the zed we know
    # zed-editor

    kaggle
    #python package manager: uv
    uv

    tailscale
    # flutter
    # dart-bin

    #camera
    guvcview
  ];

  programs.kdeconnect.enable = true;
  environment.variables = {
    JAKOS_NIXOS_VERSION = "0.3.3";
    JAKOS = "true";
    JAVA_HOME = "${pkgs.jdk21}";
    ANDROID_HOME = "${androidSdk}/libexec/android-sdk";
    ANDROID_SDK_ROOT = "${androidSdk}/libexec/android-sdk";
  };
}
