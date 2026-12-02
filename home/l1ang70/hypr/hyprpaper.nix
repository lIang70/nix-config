{
  lib,
  pkgs,
  ...
}:
let
  # Wallpaper: a dark abstract Catppuccin-style wave, pinned to a commit so it is
  # reproducible. Drop any image at assets/wallpaper.jpg to override it without touching
  # nix (the file is picked up automatically and wins over the downloaded one).
  localWallpaper = ../../../assets/wallpaper.jpg;
  fetchedWallpaper = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/zhichaoh/catppuccin-wallpapers/1023077979591cdeca76aae94e0359da1707a60e/waves/wavy_lines_v03_5120x2880.png";
    hash = "sha256-tTzLPO2Tjk0bwjGAgwOAh4XlRW0iAIYbtfshbBxBPLg=";
  };
  wallpaper = if builtins.pathExists localWallpaper then localWallpaper else fetchedWallpaper;
in
{
  services.hyprpaper = {
    enable = true;
    settings = {
      ipc = "on";
      splash = false;
      preload = [ "${wallpaper}" ];
      # ",<path>" = apply to every monitor
      wallpaper = [ ",${wallpaper}" ];
    };
  };
}
