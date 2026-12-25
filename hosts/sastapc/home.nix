{
  config,
  pkgs,
  ...
}:

{
  # Daily desktop/user apps. Heavy dev toolchains (rust, clang, gdb, go, jdk,
  # androidsdk, gcloud, ruby, hugo, protobuf, pandoc, mercurial, django) belong
  # in per-project flake.nix + .envrc (nix-direnv) devShells.
  home.packages = with pkgs; [
    gh
    git-filter-repo

    # Extra Hyprland / Wayland helpers
    hyprsunset
    pyprland

    # Applications & Media
    gimp
    obs-studio
    qbittorrent
    signal-desktop
    nautilus
  ];

  programs.starship = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      character = {
        success_symbol = "[❯](purple)";
        error_symbol = "[❯](red)";
      };
    };
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    enableZshIntegration = true;
  };

  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    defaultKeymap = "viins";

    history = {
      size = 10000;
      save = 10000;
      path = "$HOME/.zsh_history";
    };

    shellAliases = {
      ff = "nvim $(fzf --preview=\"bat --color=always {}\")";
      y = "yazi";
      lg = "lazygit";
    };

    initContent = ''
      # Source custom zshrc from Hyprland-Dots
      if [ -f "${config.home.homeDirectory}/Hyprland-Dots/config/zshrc" ]; then
        source "${config.home.homeDirectory}/Hyprland-Dots/config/zshrc"
      fi
    '';
  };

  programs.bash = {
    enable = true;
    initExtra = ''
      set -o vi
    '';
  };

  programs.readline = {
    enable = true;
    variables = {
      editing-mode = "vi";
    };
  };

  home.sessionVariables = {
    EDITOR = "nvim";
    VISUAL = "nvim";
  };

  home.stateVersion = "26.05";
}
