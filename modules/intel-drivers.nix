{
  lib,
  pkgs,
  config,
  ...
}:
let
  cfg = config.drivers.intel;
in
{
  options.drivers.intel = {
    enable = lib.mkEnableOption "Enable Intel Graphics Drivers";
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics.extraPackages = with pkgs; [
      intel-media-driver
      libvdpau-va-gl
      libva
      libva-utils
    ];
  };
}
