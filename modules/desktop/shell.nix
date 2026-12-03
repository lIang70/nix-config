# System-side prerequisites for the desktop shell itself.
#
# Noctalia is a user-level application (home/l1ang70/default.nix owns its config and its
# systemd user unit), but a few things it depends on have to exist system-wide.
_:
{
  # Noctalia plays freedesktop sound-theme sounds for its OSDs and notifications; without
  # this the sound theme is missing and those are silent.
  xdg.sounds.enable = true;

  # Power profiles: noctalia has a power-profile widget, and a mini PC still benefits from
  # the balanced/performance switch. UPower stays gated on hostFacts.laptop in
  # modules/desktop/hyprland.nix because there is no battery to report.
  services.power-profiles-daemon.enable = true;
}
