# Host layer for the throwaway VM used to look at this desktop without touching maco.
# It is aarch64 (Apple Silicon UTM), so the AMD hardware modules and Steam stay out, and
# the user layer is shared with maco unchanged.
{
  hostFacts,
  ...
}:
{
  imports = [
    # Generated inside the VM, see the header of that file
    ./hardware-configuration.nix

    # ---- core layer ----
    ../../modules/core/nix.nix
    ../../modules/core/locale.nix
    ../../modules/core/users.nix

    # ---- desktop layer ----
    # No modules/hardware/* here: a VM has none of that hardware, and the AMD modules
    # would install drivers that cannot load.
    ../../modules/desktop/hyprland.nix
    ../../modules/desktop/audio.nix
    ../../modules/desktop/fonts.nix
    ../../modules/desktop/proxy.nix

    # ---- feature layer ----
    # Gaming is imported so the switch exists, then left off below: Steam in a VM is not
    # worth the download and the guest GPU is software-rendered
    ../../modules/profiles/dev.nix
    ../../modules/profiles/gaming.nix
  ];

  networking.hostName = hostFacts.name;

  my.dev.enable = true;
  my.gaming.enable = false;

  # Lets UTM shut the guest down cleanly instead of pulling the virtual plug
  services.qemuGuest.enable = true;

  system.stateVersion = "26.05";
}
