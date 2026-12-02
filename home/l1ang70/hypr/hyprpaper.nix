# The wallpaper itself is defined once, in modules/desktop/wallpaper.nix, and exposed at
# /etc/wallpaper so the login screen (running as the greeter user) can use it too.
_: {
  services.hyprpaper = {
    enable = true;
    settings = {
      ipc = "on";
      splash = false;
      preload = [ "/etc/wallpaper" ];
      # ",<path>" = apply to every monitor
      wallpaper = [ ",/etc/wallpaper" ];
    };
  };
}
