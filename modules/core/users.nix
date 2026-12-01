{
  pkgs,
  lib,
  ...
}:
{
  users.users.l1ang70 = {
    isNormalUser = true;
    description = "l1ang70";
    # wheel          : sudo
    # networkmanager : nmcli / nm-applet
    # video/render   : 780M hardware acceleration (missing groups mean dropped frames and
    #                  software decoding in browsers)
    # audio          : audio devices
    # docker         : docker CLI without sudo (root-equivalent, see modules/profiles/dev.nix)
    extraGroups = [
      "wheel"
      "networkmanager"
      "video"
      "render"
      "audio"
      "docker"
    ];
    shell = pkgs.fish;
  };

  # Fish is the shell for this user only - root keeps bash, which is what you want for
  # `sudo -i` / rescue shells. Move this to users.defaultUserShell if you disagree.
  programs.fish.enable = true;

  # Want zsh instead:
  #   1. shell = pkgs.zsh; above;
  #   2. add programs.zsh.enable = true; in home/l1ang70/default.nix

  security.sudo.wheelNeedsPassword = true;
}
