# System-layer Hyprland: session files, portals, polkit - the parts that need root.
# The Hyprland configuration itself lives in home/l1ang70/hypr/.
{
  pkgs,
  hostFacts,
  ...
}:
{
  # The Hyprland from nixpkgs is new enough; only switch to a github:hyprwm/Hyprland input
  # + hyprland.nixosModules.default when you need plugins or the very latest features
  programs.hyprland = {
    enable = true;
    xwayland.enable = true;
    # Let Hyprland be managed as a systemd user service (cleaner logs and restarts).
    # If it complains "does not exist", the version you installed lacks this option;
    # just delete the line.
    withUWSM = true;
  };

  # No lock-screen module here on purpose: noctalia (the desktop shell) owns the lock screen
  # and authenticates through the `login` PAM service, which NixOS provides by default.
  # `xdg.sounds` and the other shell prerequisites live in modules/desktop/shell.nix.

  # Wayland essentials (polkit/keyring) sit in the same attribute set as the services below.
  # The login screen itself is Noctalia Greeter, see modules/desktop/greeter.nix.
  services = {
    gnome.gnome-keyring.enable = true; # browser/ssh/git credentials
    dbus.enable = true;
    libinput.enable = true;
    udisks2.enable = true;

    # Power button/lid handling only matters on a machine with a battery or a lid, so it is
    # driven by the hostFacts passed in from flake.nix (maco is a mini PC: no UPower)
    upower.enable = hostFacts.laptop;
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gtk
      xdg-desktop-portal-hyprland
    ];
    config = {
      common.default = [
        "hyprland"
        "gtk"
      ];
      hyprland.default = [
        "hyprland"
        "gtk"
      ];
    };
  };

  security.polkit.enable = true;

  # Touchpad gestures / clipboard / screenshot toolchain
  # Only what still has a job: the session glue around the compositor. Wallpaper, clipboard
  # history, notifications, screenshots, the lock screen and the audio mixer UI are all
  # handled by noctalia now, so hyprpaper, cliphist, mako, grim, slurp, satty, hyprlock,
  # wtype, libnotify and the duplicate pavucontrol (it lives in audio.nix) are gone.
  environment.systemPackages = with pkgs; [
    hypridle # idle daemon; its lock_cmd calls `noctalia msg session lock`
    hyprpolkitagent
    wl-clipboard # wl-copy/wl-paste are used by scripts and by nvim
    brightnessctl
    playerctl
    xdg-utils
  ];

  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1"; # Electron/Wayland
    XDG_CURRENT_DESKTOP = "Hyprland";
    XDG_SESSION_TYPE = "wayland";
    XDG_SESSION_DESKTOP = "Hyprland";
    QT_QPA_PLATFORM = "wayland;xcb";
    QT_QPA_PLATFORMTHEME = "qt6ct";
    QT_WAYLAND_DISABLE_WINDOWDECORATION = "1";
    ELECTRON_OZONE_PLATFORM_HINT = "auto";
    GDK_BACKEND = "wayland,x11";
    # fcitx5 input method environment variables. Do NOT set GTK_IM_MODULE on Wayland:
    # it makes fcitx5 bypass the Wayland text-input frontend and show its startup
    # "Wayland Diagnose" dialog. Native GTK apps use the Wayland frontend; XWayland
    # apps use XMODIFIERS. Set GTK_IM_MODULE per-app only for an X11 GTK app that needs it.
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "ibus";
  };
}
