{ ... }:
{
  imports = [
    ./terminals/tmux.nix
    ./editors/nvim.nix
    ./editors/micro.nix
    ./editors/nano.nix
    ./cli/bat.nix
    ./cli/btop.nix
    ./cli/bottom.nix
    ./cli/eza.nix
    ./cli/fzf.nix
    ./cli/git.nix
    ./cli/tealdeer.nix
    ./yazi
  ];
}
