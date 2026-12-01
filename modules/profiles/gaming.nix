# The 780M iGPU handles 1080p low/medium; high quality needs an eGPU over OCuLink.
# Only the Steam stack is enabled - add lutris/heroic/wine/mangohud/gamescope back here if
# they are ever needed.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my.gaming.enable = lib.mkEnableOption "Steam (games, Proton, Remote Play)";

  config = lib.mkIf config.my.gaming.enable {
    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true;
      dedicatedServer.openFirewall = false;

      # GE-Proton as a launchable compatibility tool, so the Steam GUI offers it next to
      # Valve's own Proton ("GE-Proton"). This replaces protonup-qt: drop the line if you
      # only ever use Valve's Proton, and bump GE by running `nix flake update`.
      extraCompatPackages = [ pkgs.proton-ge-bin ];
    };
  };
}
