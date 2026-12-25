{ pkgs, ... }:
{
  # Core Neovim deps + daily-driver LSPs; keep heavy language toolchains
  # (rust, clang/c++, zig, .NET/marksman, go, android) in per-project devShells.
  home.packages = with pkgs; [
    neovim
    ripgrep
    fd
    bat
    wl-clipboard
    lazygit
    nixd
    hyprls
    typescript-language-server
    typescript
    vscode-langservers-extracted
    pyright
    lua-language-server
    prettier
    stylua
    shfmt
    nodejs
    tree-sitter
  ];
}
