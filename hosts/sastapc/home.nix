{
  config,
  pkgs,
  ...
}:

{
  # Daily desktop/user apps. Heavy dev toolchains (rust, gdb, go, jdk,
  # androidsdk, gcloud, ruby, protobuf, pandoc, mercurial) belong
  # in per-project flake.nix + .envrc (nix-direnv) devShells.
  home.packages = with pkgs; [
    gh
    git-filter-repo
    hugo
    (python3.withPackages (
      ps: with ps; [
        django
        pip
        black
      ]
    ))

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
      # Minimal apple prompt with vcs_info (no oh-my-zsh overhead)
      function toon {
        echo -n ""
      }

      autoload -Uz vcs_info add-zsh-hook
      zstyle ':vcs_info:*' check-for-changes true
      zstyle ':vcs_info:*' unstagedstr '%F{red}*'
      zstyle ':vcs_info:*' stagedstr '%F{yellow}+'
      zstyle ':vcs_info:*' actionformats '%F{5}[%F{2}%b%F{3}|%F{1}%a%c%u%F{5}]%f '
      zstyle ':vcs_info:*' formats '%F{5}[%F{2}%b%c%u%F{5}]%f '
      zstyle ':vcs_info:svn:*' branchformat '%b'
      zstyle ':vcs_info:svn:*' actionformats '%F{5}[%F{2}%b%F{1}:%F{3}%i%F{3}|%F{1}%a%c%u%F{5}]%f '
      zstyle ':vcs_info:svn:*' formats '%F{5}[%F{2}%b%F{1}:%F{3}%i%c%u%F{5}]%f '
      zstyle ':vcs_info:*' enable git cvs svn

      theme_precmd () {
        vcs_info
      }

      setopt prompt_subst
      PROMPT='%F{magenta}$(toon)%f %~/ ''${vcs_info_msg_0_}%f'

      add-zsh-hook precmd theme_precmd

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
