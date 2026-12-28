# The 780M iGPU handles 1080p low/medium; high quality needs an eGPU over OCuLink.
# Steam + the usual Linux gaming helpers: gamemode (CPU governor/renice), mangohud
# (FPS/GPU overlay) and gamescope (FSR upscaling, micro-compositor).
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

    # `gamemoderun` talks to the gamemoded user service; mangohud is preloaded into
    # the game (the nixpkgs package ships both 32- and 64-bit builds).
    programs.gamemode.enable = true;

    environment.systemPackages = with pkgs; [
      mangohud
      gamescope
    ];
  };
}
