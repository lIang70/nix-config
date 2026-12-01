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

  # No display manager; log in on a TTY and run `Hyprland` (or use greetd/tuigreet)
  # Wayland essentials (polkit/keyring) sit in the same attribute set as the services below
  services = {
    greetd = {
      enable = true;
      settings = {
        default_session = {
          # With withUWSM the recommended form is:
          #   command = "${pkgs.uwsm}/bin/uwsm start -S -F hyprland-uwsm.desktop";
          command = "${pkgs.tuigreet}/bin/tuigreet --time --remember --cmd Hyprland";
          user = "greeter";
        };
      };
    };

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
  environment.systemPackages = with pkgs; [
    hyprpaper
    hypridle
    hyprlock
    hyprpolkitagent
    wl-clipboard
    cliphist
    grim
    slurp
    satty
    wtype
    brightnessctl
    playerctl
    libnotify
    mako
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
