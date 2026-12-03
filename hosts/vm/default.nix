# Host layer for the throwaway VM used to look at this desktop without touching maco.
# It is aarch64 (Apple Silicon UTM), so the AMD hardware modules and Steam stay out, and
# the user layer is shared with maco unchanged.
{
  hostFacts,
  lib,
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
    ../../modules/desktop/flatpak.nix
    ../../modules/desktop/proxy.nix
    ../../modules/desktop/greeter.nix
    ../../modules/desktop/shell.nix
    ../../modules/desktop/wallpaper.nix

    # ---- feature layer ----
    # Gaming is imported so the switch exists, then left off below: Steam in a VM is not
    # worth the download and the guest GPU is software-rendered
    ../../modules/profiles/dev.nix
    ../../modules/profiles/gaming.nix
  ];

  networking.hostName = hostFacts.name;

  # Same user layer as maco. Without this the VM would boot a bare system: no ghostty, no
  # Hyprland/Noctalia config, no fish aliases - all of that lives in home/.
  home-manager.users.l1ang70 = import ../../home/l1ang70;

  # The generated hardware-configuration.nix never contains a boot loader, so a VM has to
  # be told which one to use or evaluation stops with "You must set
  # boot.loader.grub.devices". mkDefault keeps it overridable: if this VM was installed
  # with GRUB instead (check `bootctl status` or the loader section of the VM's original
  # configuration.nix), override this and set boot.loader.grub.devices = [ "/dev/vda" ].
  boot.loader = {
    systemd-boot = {
      enable = lib.mkDefault true;
      configurationLimit = 3;
    };
    # UTM/QEMU efivars are not always writable; not touching them keeps activation quiet
    efi.canTouchEfiVariables = lib.mkDefault false;
  };

  my.dev.enable = true;
  my.gaming.enable = false;

  # Lets UTM shut the guest down cleanly instead of pulling the virtual plug
  services.qemuGuest.enable = true;

  system.stateVersion = "26.05";
}
