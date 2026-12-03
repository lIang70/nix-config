# Flatpak (Flathub apps). The runtime is provided here; the xdg-desktop-portal wiring
# comes from modules/desktop/hyprland.nix, so Flathub GUIs work under Wayland.
_: {
  services.flatpak.enable = true;

  # Add Flathub once, as your user:
  #   flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  #   flatpak install flathub <app-id>          # e.g. org.gnome.Calculator
  #
  # This nixpkgs has no `services.flatpak.packages`, so apps are installed imperatively;
  # they live in ~/.local/share/flatpak and survive rebuilds.
}
