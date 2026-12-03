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

  # Noctalia (the desktop shell, user layer) authenticates its lock screen through the
  # `login` PAM service, which NixOS already provides. This stays enabled only so that
  # hyprlock remains usable as a fallback lock screen - it needs its own PAM service.
  # `xdg.sounds` and any other shell prerequisites live in modules/desktop/shell.nix.
  programs.hyprlock.enable = true;

  # Wayland essentials (polkit/keyring) sit in the same attribute set as the services below.
  # The login screen itself is ReGreet, see modules/desktop/greeter.nix.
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
  # history, notifications and screenshots are all handled by noctalia now, so hyprpaper,
  # cliphist, mako, grim, slurp and satty are gone from here.
  environment.systemPackages = with pkgs; [
    hypridle # idle daemon; its lock_cmd calls `noctalia msg session lock`
    hyprlock # fallback lock screen only
    hyprpolkitagent
    wl-clipboard # wl-copy/wl-paste are used by scripts and by nvim
    wtype
    brightnessctl
    playerctl
    libnotify # notify-send for scripts
    pavucontrol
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
    # fcitx5 input method environment variables (mainly for XWayland apps; Wayland-native
    # apps talk to fcitx5 through the wayland frontend enabled in core/locale.nix)
    GTK_IM_MODULE = "fcitx";
    QT_IM_MODULE = "fcitx";
    XMODIFIERS = "@im=fcitx";
    SDL_IM_MODULE = "fcitx";
    GLFW_IM_MODULE = "ibus";
  };
}
