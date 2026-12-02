# Lock screen, styled to match the login screen (modules/desktop/greeter.nix) and the bar:
# the same wallpaper behind a blur, Maple Mono, the Catppuccin Mocha palette and the same
# rounded/blue-outlined input field.
_: {
  programs.hyprlock = {
    enable = true;

    settings = {
      general = {
        hide_cursor = true;
        # give hyprlock a moment to draw the blurred wallpaper before the password is
        # accepted, otherwise keystrokes typed "into the lock" are lost
        grace = 1;
      };

      background = [
        {
          monitor = "";
          path = "/etc/wallpaper";
          blur_passes = 3;
          blur_size = 8;
          # darken the wallpaper so the clock stays readable on bright walls
          brightness = 0.7;
          color = "rgba(30, 30, 46, 0.55)";
          vibrancy = 0.2;
        }
      ];

      # One rounded "card" behind the clock and the password field
      shape = [
        {
          monitor = "";
          size = "420, 300";
          position = "0, 0";
          halign = "center";
          valign = "center";
          rounding = 20;
          color = "rgba(30, 30, 46, 0.35)";
          border_size = 2;
          border_color = "rgba(137, 180, 250, 0.55)";
        }
      ];

      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = "Maple Mono NF CN";
          font_size = 88;
          color = "rgba(205, 214, 244, 1.0)";
          position = "0, 130";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "Hi, $USER";
          font_family = "Maple Mono NF CN";
          font_size = 18;
          color = "rgba(166, 173, 200, 1.0)";
          position = "0, 45";
          halign = "center";
          valign = "center";
        }
      ];

      input-field = [
        {
          monitor = "";
          size = "300, 50";
          position = "0, -35";
          halign = "center";
          valign = "center";
          rounding = 12;
          outline_thickness = 2;
          outer_color = "rgba(137, 180, 250, 1.0)";
          inner_color = "rgba(30, 30, 46, 0.85)";
          font_color = "rgba(205, 214, 244, 1.0)";
          font_family = "Maple Mono NF CN";
          placeholder_text = "<span foreground='#6c7086'>password</span>";
          fail_text = "<i>$FAIL <b>($ATTEMPTS)</b></i>";
          fail_color = "rgba(243, 139, 168, 1.0)";
          capslock_color = "rgba(249, 226, 175, 1.0)";
          check_color = "rgba(166, 227, 161, 1.0)";
          dots_size = 0.25;
          dots_spacing = 0.2;
        }
      ];
    };
  };
}
