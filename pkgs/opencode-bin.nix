# Prebuilt OpenCode CLI.
#
# nixpkgs' opencode builds from source and needs a ~4 GiB node_modules
# fixed-output derivation. Use the official standalone release binary instead.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  installShellFiles,
  makeBinaryWrapper,
  opencode,
  ripgrep,
  wayland,
  writableTmpDirAsHomeHook,
  version ? opencode.version,
}: let
  platform =
    {
      x86_64-linux = "linux-x64";
    }.${
      stdenv.hostPlatform.system
    } or (throw "opencode-bin: unsupported platform ${stdenv.hostPlatform.system}");

  # One hash per release. Keep this in sync with pkgs.opencode's version.
  hashes = {
    "2.2.5" = "sha256-CfRDAsEP0DaRL1nIH9Gu9d9F3Qb2SRl/nfybvip5YU4=";
  };
in
  stdenv.mkDerivation {
    pname = "opencode-bin";
    inherit version;

    src = fetchurl {
      url = "https://github.com/anomalyco/opencode/releases/download/v${version}/opencode-${platform}.tar.gz";
      hash =
        hashes.${version}
        or (throw "opencode-bin: no hash for OpenCode ${version}; add one to pkgs/opencode-bin.nix");
    };

    sourceRoot = ".";

    nativeBuildInputs = [
      autoPatchelfHook
      installShellFiles
      makeBinaryWrapper
      writableTmpDirAsHomeHook
    ];

    buildInputs = [
      stdenv.cc.cc.lib
      wayland
    ];

    dontConfigure = true;
    dontBuild = true;
    dontStrip = true;
    dontAutoPatchelf = true;

    installPhase = ''
      runHook preInstall

      install -Dm755 opencode $out/bin/opencode

      # Patch the interpreter before running the binary to generate completions.
      autoPatchelf $out

      wrapProgram $out/bin/opencode \
        --set OPENCODE_DISABLE_AUTOUPDATE true \
        --suffix PATH : ${lib.makeBinPath [ripgrep]} \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [stdenv.cc.cc.lib wayland]}

      # Give it a clean temp dir: the source tarball's `opencode` file occupies
      # $TMPDIR/opencode, which the binary wants to mkdir. Generate sequentially
      # so the parallel runs don't race on it.
      completion_tmp=$(mktemp -d)
      TMPDIR=$completion_tmp $out/bin/opencode --completions bash > completions.bash
      TMPDIR=$completion_tmp $out/bin/opencode --completions zsh > completions.zsh
      TMPDIR=$completion_tmp $out/bin/opencode --completions fish > completions.fish

      installShellCompletion --cmd opencode \
        --bash completions.bash \
        --zsh completions.zsh \
        --fish completions.fish

      runHook postInstall
    '';

    meta = {
      description = "AI coding agent, built for the terminal (prebuilt binary)";
      homepage = "https://opencode.ai";
      license = lib.licenses.mit;
      mainProgram = "opencode";
      platforms = ["x86_64-linux"];
    };
  }
