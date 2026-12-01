{
  config,
  lib,
  pkgs,
  ...
}:
let
  # Drop any image into assets/ at the repo root, named wallpaper.jpg, and it takes effect.
  # Skipped automatically when the file is missing, so the build never fails.
  # Path depth: home/l1ang70/hypr/ -> ../../../assets
  wallpaper = ../../../assets/wallpaper.jpg;
in
{
  services.hyprpaper = lib.mkIf (builtins.pathExists wallpaper) {
    enable = true;
    settings = {
      ipc = "on";
      splash = false;
      preload = [ "${wallpaper}" ];
      wallpaper = [ ",${wallpaper}" ];
    };
  };
}
