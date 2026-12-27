# Login screen: Noctalia Greeter, the greetd greeter from the Noctalia project.
#
# It replaces ReGreet on cage and matches the Noctalia desktop shell and lock screen:
# same wallpaper (/etc/wallpaper), Catppuccin Mocha palette, Maple Mono font and Bibata
# cursor. The greeter runs as the `greeter` user before any user session exists, so
# everything it reads has to be system-level. Noctalia Greeter ships its own wlroots
# session wrapper (no cage needed) and discovers sessions under /run/current-system/sw.
#
# The Noctalia module also enables greetd, accounts-daemon and Polkit, and writes
# greeter.toml to /var/lib/noctalia-greeter/ on every activation.
{ pkgs, inputs, ... }:
let
  # 26.11 still ships Noctalia Greeter 1.7.1; the unstable pin carries 1.7.3.
  unstablePkgs = inputs."nixpkgs-unstable".legacyPackages.${pkgs.stdenv.hostPlatform.system};
in
{
  services.displayManager.noctalia-greeter = {
    enable = true;
    package = unstablePkgs.noctalia-greeter;

    # Allow `noctalia msg greeter-sync` (and the shell's [shell.greeter_sync] auto_sync)
    # to push wallpaper/palette/monitor layout to the greeter through the constrained
    # Polkit action without an authentication prompt. The module installs the matching
    # rule and the pkexec wrapper.
    passwordlessSyncUsers = [ "l1ang70" ];

    settings = {
      session.default = "Hyprland";

      appearance = {
        # A complete Synced palette is what makes Noctalia Greeter apply the custom
        # corner radius and font below (built-in schemes always use radius scale 1.0 and
        # the default font). These are the exact Catppuccin Mocha values the desktop
        # shell uses, so the login screen matches desktop and lock screen.
        scheme = "Synced";
        theme_mode = "dark";
        corner_radius_scale = 1.8;
        font_family = "Maple Mono NF CN";
        # Keep the color-scheme picker out of the way; the desktop palette is pinned.
        scheme_selector_position = "hidden";
        palette = {
          primary = "#cba6f7";
          on_primary = "#11111b";
          secondary = "#fab387";
          on_secondary = "#11111b";
          tertiary = "#94e2d5";
          on_tertiary = "#11111b";
          error = "#f38ba8";
          on_error = "#11111b";
          surface = "#1e1e2e";
          on_surface = "#cdd6f4";
          surface_variant = "#313244";
          on_surface_variant = "#a3b4eb";
          outline = "#4c4f69";
          shadow = "#11111b";
          hover = "#94e2d5";
          on_hover = "#11111b";
        };
        wallpaper = {
          path = "/etc/wallpaper";
          fill_mode = "crop";
          # Soften the wavy wallpaper and wash it with surface color for readable text,
          # mirroring the lock screen backdrop.
          blur = 0.45;
          tint = 0.35;
        };
      };

      clock = {
        time_format = "{:%H:%M}";
        date_format = "%A · %d %B";
        time_font_size = 64.0;
        date_font_size = 15.0;
      };

      cursor = {
        theme = "Bibata-Modern-Classic";
        size = 24;
        path = "${pkgs.bibata-cursors}/share/icons";
      };

      keyboard.layout = "us";
    };
  };
}
