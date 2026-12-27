# Single source of truth for the desktop wallpaper.
#
# It lives at a *system* path (/etc/wallpaper) instead of only inside the user's
# home-manager config, because the login screen (Noctalia Greeter) runs as the `greeter`
# user and cannot see anything under /home/l1ang70. Noctalia (desktop + lock screen) and
# Noctalia Greeter all point here, so changing the image changes the greeter, the lock
# screen and the desktop at once.
#
# Drop an image at assets/wallpaper.jpg to override the downloaded one.
{ pkgs, ... }:
let
  localWallpaper = ../../assets/wallpaper.jpg;

  # Pinned to a commit so the same bytes are used forever; `nix build` of this file is
  # what verifies the hash.
  fetchedWallpaper = pkgs.fetchurl {
    url = "https://raw.githubusercontent.com/zhichaoh/catppuccin-wallpapers/1023077979591cdeca76aae94e0359da1707a60e/waves/wavy_lines_v03_5120x2880.png";
    hash = "sha256-tTzLPO2Tjk0bwjGAgwOAh4XlRW0iAIYbtfshbBxBPLg=";
  };
in
{
  environment.etc."wallpaper".source =
    if builtins.pathExists localWallpaper then localWallpaper else fetchedWallpaper;
}
