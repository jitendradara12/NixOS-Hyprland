# 💫 https://github.com/LinuxBeginnings 💫 #
# Main default config for sastapc
{
  pkgs,
  lib,
  host,
  username,
  options,
  config,
  ...
}: let
  inherit (import ./variables.nix) keyboardLayout;

  # Stock appimage-run is missing libzstd, which NectarLink links against.
  appimageRun = pkgs.appimage-run.override {
    extraPkgs = p: [p.zstd];
  };

  # Realme Book (CloudProXXXX, ALC269VB) UCM2 override:
  # - Replaces confusing fallback "Stereo Microphone" (Mic2) with "Headset Microphone"
  # - Couples headset mic availability to Headphone Jack (0x21), since 0x18 uses NO_PRESENCE
  # - Enables Capture Switch/Volume and Headset Mic Boost Volume (+24 dB)
  hiFiRealme = pkgs.writeText "HiFi-realme-cloudpro.conf" ''
    Include.base.File "/Intel/sof-hda-dsp/HiFi.conf"

    If.no_input_source {
      Condition {
        Type ControlExists
        Control "name='Input Source'"
      }
      False {
        RemoveDevice."Mic2" "Mic2"
        SectionDevice."Headset" {
          Comment "Headset Microphone"

          If.hs_boost {
            Condition {
              Type ControlExists
              Control "name='Headset Mic Boost Volume'"
            }
            True {
              EnableSequence [
                cset "name='Capture Switch' on"
                cset "name='Capture Volume' 31"
                cset "name='Headset Mic Boost Volume' 2"
              ]
              Value.CaptureMasterElem "Headset Mic Boost"
            }
            False.If.mic_boost {
              Condition {
                Type ControlExists
                Control "name='Mic Boost Volume'"
              }
              True {
                EnableSequence [
                  cset "name='Capture Switch' on"
                  cset "name='Capture Volume' 31"
                  cset "name='Mic Boost Volume' 2"
                ]
                Value.CaptureMasterElem "Mic Boost"
              }
              False {
                EnableSequence [
                  cset "name='Capture Switch' on"
                  cset "name='Capture Volume' 31"
                ]
              }
            }
          }

          Value {
            CapturePriority 200
            CapturePCM "hw:''${CardId}"
            CaptureMixerElem "Capture"
            CaptureVolume "Capture Volume"
            CaptureSwitch "Capture Switch"
            JackControl "Headphone Jack"
          }
        }
      }
    }
  '';

  ucm2Realme = pkgs.runCommand "alsa-ucm-conf-realme" {} ''
    mkdir -p $out
    cp -a ${pkgs.alsa-ucm-conf}/share/alsa/ucm2/. $out/
    chmod -R u+w $out

    cp ${hiFiRealme} $out/Intel/sof-hda-dsp/HiFi-realme-cloudpro.conf
    cp $out/Intel/sof-hda-dsp/sof-hda-dsp.conf $out/Intel/sof-hda-dsp/realme-CloudProXXXX-MP-CloudPro.conf
    substituteInPlace $out/Intel/sof-hda-dsp/realme-CloudProXXXX-MP-CloudPro.conf \
      --replace-fail '"/Intel/sof-hda-dsp/HiFi.conf"' '"/Intel/sof-hda-dsp/HiFi-realme-cloudpro.conf"'
    ln -s ../../Intel/sof-hda-dsp/realme-CloudProXXXX-MP-CloudPro.conf \
      $out/conf.d/sof-hda-dsp/realme-CloudProXXXX-MP-CloudPro.conf
  '';
in {
  imports = [
    ./hardware.nix
    ./users.nix
    ./packages-fonts.nix
    ../../modules/amd-drivers.nix
    ../../modules/nvidia-drivers.nix
    ../../modules/nvidia-prime-drivers.nix
    ../../modules/intel-drivers.nix
    ../../modules/vm-guest-services.nix
    ../../modules/local-hardware-clock.nix
  ];

  # BOOT Loader Settings (GRUB EFI mode)
  boot = {
    kernelPackages = pkgs.linuxPackages_latest;

    kernelParams = [
      "systemd.mask=dev-tpmrm0.device" # mask that stupid 1.5 mins systemd bug
      "nowatchdog"
      "modprobe.blacklist=iTCO_wdt" # watchdog for Intel
    ];

    # Virtual camera for NectarLink's phone-as-webcam feature
    kernelModules = ["v4l2loopback"];
    extraModulePackages = [config.boot.kernelPackages.v4l2loopback];
    extraModprobeConfig = ''
      options v4l2loopback exclusive_caps=1 card_label="NectarLink Webcam"
      # Enable 3.5mm headset microphone on pin 0x18 (ALC269VB, Realme CloudProXXXX)
      options snd_sof_intel_hda_generic hda_model=sony-nomic
    '';

    initrd = {
      availableKernelModules = [
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "usb_storage"
        "sd_mod"
      ];
      kernelModules = [];
    };

    # Disable systemd-boot
    loader.systemd-boot.enable = false;

    # Enable GRUB in EFI mode
    loader.grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      useOSProber = true; # Detect Windows & Fedora
      configurationName = "${host}";
      extraEntries = ''
        menuentry "Fedora Linux (Btrfs subvol=root)" --class fedora --class gnu-linux --class gnu --class os {
          insmod part_gpt
          insmod btrfs
          search --no-floppy --fs-uuid --set=root a40abff3-854e-46d5-9b8c-19a81af460db
          linux /vmlinuz-7.1.3-200.fc44.x86_64 root=UUID=53bfa245-93cc-4980-b479-c59dda505bbe rootflags=subvol=root ro quiet
          initrd /initramfs-7.1.3-200.fc44.x86_64.img
        }
      '';
    };

    loader.efi = {
      canTouchEfiVariables = true;
      efiSysMountPoint = "/boot/efi";
    };

    loader.timeout = 5;

    # Make /tmp a tmpfs
    tmp = {
      useTmpfs = false;
      tmpfsSize = "30%";
    };

    # Appimage Support
    binfmt.registrations.appimage = {
      wrapInterpreterInShell = false;
      interpreter = "${appimageRun}/bin/appimage-run";
      recognitionType = "magic";
      offset = 0;
      mask = ''\xff\xff\xff\xff\x00\x00\x00\x00\xff\xff\xff'';
      magicOrExtension = ''\x7fELF....AI\x02'';
    };

    plymouth.enable = true;
  };

  # Driver options (Enable Intel for Intel Iris Xe integrated graphics)
  drivers = {
    amdgpu.enable = false;
    intel.enable = true;
    nvidia.enable = false;
    nvidia-prime.enable = false;
  };
  vm.guest-services.enable = false;
  local.hardware-clock.enable = false;

  # Networking
  networking = {
    networkmanager.enable = true;
    hostName = "${host}";
    timeServers = options.networking.timeServers.default ++ ["pool.ntp.org"];
  };

  # Set your time zone automatically based on IP location
  services.automatic-timezoned.enable = true;

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_US.UTF-8";
    LC_IDENTIFICATION = "en_US.UTF-8";
    LC_MEASUREMENT = "en_US.UTF-8";
    LC_MONETARY = "en_US.UTF-8";
    LC_NAME = "en_US.UTF-8";
    LC_NUMERIC = "en_US.UTF-8";
    LC_PAPER = "en_US.UTF-8";
    LC_TELEPHONE = "en_US.UTF-8";
    LC_TIME = "en_US.UTF-8";
  };

  # Services to start
  services = {
    xserver = {
      enable = true; # enabled for sddm / Xwayland
      xkb = {
        layout = "${keyboardLayout}";
        variant = "";
      };
    };

    # Enable SDDM display manager
    displayManager.sddm = {
      enable = true;
      wayland.enable = true;
    };
    displayManager.ly.enable = lib.mkForce false;

    smartd = {
      enable = false;
      autodetect = true;
    };

    gvfs.enable = true;
    tumbler.enable = true;
    udisks2.enable = true;

    pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
      wireplumber = {
        enable = true;
        extraScripts."default-nodes/ignore-sink-default-source.lua" = ''
          local log = Log.open_topic ("s-default-nodes")

          SimpleEventHook {
            name = "default-nodes/ignore-sink-default-source",
            after = {
              "default-nodes/find-selected-default-node",
              "default-nodes/find-stored-default-node",
            },
            before = "default-nodes/find-best-default-node",
            interests = {
              EventInterest {
                Constraint { "event.type", "=", "select-default-node" },
              },
            },
            execute = function (event)
              local props = event:get_properties ()
              if props ["default-node.type"] ~= "audio.source" then
                return
              end

              local selected_node = event:get_data ("selected-node")
              if not selected_node then
                return
              end

              local available_nodes = event:get_data ("available-nodes")
              available_nodes = available_nodes and available_nodes:parse ()
              if not available_nodes then
                return
              end

              local selected_is_sink = false
              local has_real_source = false
              for _, node_props in ipairs (available_nodes) do
                local mc = node_props ["media.class"]
                if mc ~= "Audio/Sink" then
                  has_real_source = true
                end
                if node_props ["node.name"] == selected_node and mc == "Audio/Sink" then
                  selected_is_sink = true
                end
              end

              if selected_is_sink and has_real_source then
                log:info ("ignoring monitor/sink node " .. tostring (selected_node) .. " as default audio.source")
                event:set_data ("selected-node", nil)
                event:set_data ("selected-node-priority", 0)
                event:set_data ("selected-route-priority", 0)
              end
            end
          }:register ()
        '';
        extraConfig."50-realme-audio" = {
          "wireplumber.components" = [
            {
              name = "default-nodes/ignore-sink-default-source.lua";
              type = "script/lua";
              # Do not include "monitor" in provides; WirePlumber's built-in
              # provides="~monitor.*" rule adds after=[support.standard-event-source],
              # colliding with provides="~hooks.*" before=[support.standard-event-source].
              provides = "hooks.default-nodes.ignore-sink-source";
            }
          ];
          "wireplumber.profiles" = {
            main = {
              "hooks.default-nodes.ignore-sink-source" = "required";
            };
          };
        };
      };
    };

    udev.enable = true;
    envfs.enable = true;
    dbus.enable = true;

    fstrim = {
      enable = true;
      interval = "weekly";
    };

    libinput.enable = true;

    rpcbind.enable = true;
    nfs.server.enable = false;

    openssh.enable = true;
    flatpak.enable = true;

    blueman.enable = true;

    fwupd.enable = true;
    upower.enable = true;

    gnome.gnome-keyring.enable = true;

    # Enable PostgreSQL database service
    postgresql = {
      enable = true;
      package = pkgs.postgresql_16;
    };
  };

  systemd.services.flatpak-repo = {
    path = [pkgs.flatpak];
    script = ''
      flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    '';
  };

  # zram swap - optimized for no hibernation
  zramSwap = {
    enable = true;
    priority = 100;
    memoryPercent = 50; # 50% RAM = optimal for zstd compression
    swapDevices = 1; # number of zram devices (1 is recommended)
    algorithm = "zstd"; # best compression ratio/speed balance
  };

  powerManagement = {
    enable = true;
    cpuFreqGovernor = "schedutil";
  };

  # Bluetooth
  hardware = {
    bluetooth = {
      enable = true;
      powerOnBoot = true;
      settings = {
        General = {
          Enable = "Source,Sink,Media,Socket";
          Experimental = true;
        };
      };
    };
  };

  # Security / Polkit
  security = {
    rtkit.enable = true;
    polkit.enable = true;
    polkit.extraConfig = ''
      polkit.addRule(function(action, subject) {
        if (
          subject.isInGroup("users")
            && (
              action.id == "org.freedesktop.login1.reboot" ||
              action.id == "org.freedesktop.login1.reboot-multiple-sessions" ||
              action.id == "org.freedesktop.login1.power-off" ||
              action.id == "org.freedesktop.login1.power-off-multiple-sessions"
            )
          )
        {
          return polkit.Result.YES;
        }
      });

      // Allow wheel group to mount system and external drives via udisks2 (Windows/Fedora drives in Nautilus)
      polkit.addRule(function(action, subject) {
        if (
          subject.isInGroup("wheel")
            && action.id.indexOf("org.freedesktop.udisks2.") === 0
        )
        {
          return polkit.Result.YES;
        }
      });
    '';
  };
  security.pam.services.swaylock = {
    text = ''
      auth include login
    '';
  };
  # Disable PAM fprint for hyprlock so its native parallel fingerprint auth works
  security.pam.services.hyprlock.fprintAuth = lib.mkForce false;
  # Custom PAM configuration for SDDM to swap password and fingerprint order
  # This allows pressing Enter on an empty password to activate fingerprint,
  # or typing a password and pressing Enter to login instantly without a 30s delay.
  security.pam.services.sddm.text = ''
    # Account management.
    account include login

    # Authentication management.
    auth sufficient ${pkgs.linux-pam}/lib/security/pam_unix.so likeauth nullok try_first_pass
    auth sufficient ${pkgs.fprintd}/lib/security/pam_fprintd.so
    auth include login

    # Password management.
    password include login

    # Session management.
    session include login
  '';
  security.pam.services.login.fprintAuth = lib.mkForce false;
  # Enable fprint for polkit-1 and sudo
  security.pam.services.polkit-1.fprintAuth = true;
  security.pam.services.sudo.fprintAuth = true;
  # Place fingerprint auth after password auth for sudo (order 11800 > unix order 11700)
  # This allows typing password + Enter for instant password auth, or Enter on blank to use fingerprint.
  security.pam.services.sudo.rules.auth.fprintd.order = 11800;

  # Nix configuration
  nix = {
    settings = {
      auto-optimise-store = true;
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # Limit parallel build resources to prevent RAM exhaustion and system crashes
      cores = 4; # Use 4 cores per build job (fulfills >= 4 cores requirement without overwhelming 8GB RAM)
      max-jobs = 1; # Build 1 package at a time to prevent concurrent heavy C++/Rust compilations

      substituters = [
        "https://cache.nixos.org?priority=10"
        "https://nix-community.cachix.org"
        "https://hyprland.cachix.org"
        "https://ags.cachix.org"
        "https://catppuccin.cachix.org"
        "https://cache.numtide.com"
      ];
      trusted-public-keys = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
        "ags.cachix.org-1:vuB2I3WFuTxn8KDRWYbPMC+FZELzyDH57wYUx438e6o="
        "catppuccin.cachix.org-1:noG/4HkbhJb+lUAdKrph6LaozJvAeEEZj4N732IysmU="
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    optimise = {
      automatic = true;
      dates = ["weekly"];
    };
  };

  # OpenGL / graphics
  hardware.graphics = {
    enable = true;
  };

  console.keyMap = "${keyboardLayout}";

  # For Electron apps to use Wayland
  environment.sessionVariables.NIXOS_OZONE_WL = "1";
  # For Hyprland QT Support
  environment.sessionVariables.QML_IMPORT_PATH = "${pkgs.hyprland-qt-support}/lib/qt-6/qml";
  # Card-scoped UCM2 override for Realme CloudProXXXX (ALC269VB headset mic + boost)
  environment.sessionVariables.ALSA_CONFIG_UCM2 = "${ucm2Realme}";
  systemd.user.services.wireplumber.environment.ALSA_CONFIG_UCM2 = "${ucm2Realme}";
  systemd.user.services.pipewire.environment.ALSA_CONFIG_UCM2 = "${ucm2Realme}";

  # Enable nix-ld to run unpatched dynamic binaries (critical for Mason/VS Code LSPs)
  programs.nix-ld.enable = true;
  services.tailscale.enable = true;
  system.stateVersion = "26.05"; # Match target install
}
