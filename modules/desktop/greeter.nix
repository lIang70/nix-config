# Login screen: ReGreet on cage, instead of the TTY greeter (tuigreet).
#
# The point is consistency with the lock screen (hyprlock, configured in
# home/l1ang70/hypr/hyprlock.nix): same wallpaper (/etc/wallpaper), same Catppuccin Mocha
# theme, same Maple Mono font, same Bibata cursor. ReGreet runs as the `greeter` user, so
# all of that has to be installed at the system level - that is what the module below does.
#
# ReGreet's module also enables greetd and sets the session command itself.
{ pkgs, ... }:
let
  # nixpkgs ships catppuccin-gtk for frappe/blue by default; the desktop uses mocha/blue,
  # so override it and reuse it for the user (home/l1ang70/default.nix) as well.
  catppuccinGtk = pkgs.catppuccin-gtk.override {
    variant = "mocha";
    accents = [ "blue" ];
    size = "standard";
  };
in
{
  programs.regreet = {
    enable = true;

    # -s keeps VT switching enabled, i.e. Ctrl+Alt+F2 still gets you a getty. On a VM where
    # the compositor might fail to start (no usable DRM device), that is the way back in.
    cageArgs = [ "-s" ];

    settings = {
      background = {
        path = "/etc/wallpaper";
        fit = "Cover";
      };
      GTK.application_prefer_dark_theme = true;
      # Reboot/poweroff buttons in the greeter
      commands = {
        reboot = [
          "systemctl"
          "reboot"
        ];
        poweroff = [
          "systemctl"
          "poweroff"
        ];
      };
    };

    theme = {
      name = "catppuccin-mocha-blue-standard";
      package = catppuccinGtk;
    };

    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };

    cursorTheme = {
      name = "Bibata-Modern-Classic";
      package = pkgs.bibata-cursors;
    };

    font = {
      name = "Maple Mono NF CN";
      package = pkgs.maple-mono.NF-CN;
      size = 12;
    };

    # Round the panel and the entry so the greeter echoes the waybar pills and hyprlock's
    # input field.
    extraCss = ''
      window, .background {
        border-radius: 16px;
      }

      entry, button, .suggested-action {
        border-radius: 10px;
        padding: 6px 12px;
      }
    '';
  };
}
