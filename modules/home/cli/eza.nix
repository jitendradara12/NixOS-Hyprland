{ ... }:
{
  programs.eza = {
    enable = true;
    icons = "auto";
    enableBashIntegration = true;
    enableZshIntegration = true;
    enableFishIntegration = false;
    git = true;

    extraOptions = [
      "--group-directories-first"
      "--no-quotes"
      "--header"
      "--git-ignore"
      "--classify"
      "--hyperlink"
    ];
  };

  home.shellAliases = {
    ":q" = "exit";
    sv = "sudo nvim";
    v = "nvim";
    c = "clear";
    ls = "eza";
    lt = "eza --tree --level=2";
    ll = "eza -a --no-user --long";
    la = "eza -lah";
    lsbc = "lsblk -f | bat -l conf -p";
    jctl = "journalctl -p 3 -xb";
    notes = "nvim ~/notes.txt";
    notes2 = "nvim ~/notes2.txt";
    man = "batman";
    dysk = "dysk -c label+default";
  };
}
