# The Hyprland configuration itself. home-manager renders these settings into
# ~/.config/hypr/hyprland.conf.
# Note: use either this file or a hand-written config, never manage both.
{ lib, ... }:
{
  # Hyprland prefers ~/.config/hypr/hyprland.lua over hyprland.conf when both exist
  # (ConfigManager checks the .lua extension first). Before configType was pinned to
  # hyprlang, home-manager generated that file, and a leftover copy aborts the whole config
  # load - which shows up as one error at login and no exec-once, i.e. no fcitx5, no bar.
  # Drop it if it is one of our old store symlinks; a hand-written file is left alone.
  home.activation.removeStaleHyprlandLua = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    stale="$HOME/.config/hypr/hyprland.lua"
    if [ -L "$stale" ] && readlink "$stale" | grep -q '^/nix/store/'; then
      run rm -f "$stale"
    fi
  '';

  wayland.windowManager.hyprland = {
    enable = true;

    # home-manager >= 26.05 defaults this to "lua" when home.stateVersion is 26.05, and
    # its Lua renderer emits `hl.$mod("SUPER")` for `$`-prefixed settings - which is not
    # valid Lua (`$` cannot appear in an identifier), so Hyprland dies with
    #   hyprland.lua:5: <name> expected near '$'
    # This file is written in hyprlang ("$mod" = ...), and hyprlang is fully supported, so
    # pin the format instead of converting everything to `_var` syntax. CI runs
    # `Hyprland --verify-config` on the generated file, which is what caught it.
    configType = "hyprlang";

    # To use the latest Hyprland from a flake instead of nixpkgs:
    #   1. add a hyprland input in flake.nix (with nixpkgs follows)
    #   2. package = inputs.hyprland.packages.${pkgs.stdenv.hostPlatform.system}.hyprland;
    systemd.enable = true;

    settings = {
      "$mod" = "SUPER";
      "$terminal" = "ghostty";
      # Noctalia's launcher panel (was anyrun); the shell itself is a systemd user service
      "$menu" = "noctalia msg panel-toggle launcher";

      monitor = [ ",preferred,auto,1" ];

      # Only things without a systemd user unit belong here. The desktop shell
      # (noctalia), idle daemon (hypridle) and notification daemon (noctalia's) are all
      # systemd user services, so listing them here would start a second copy - that is
      # what put two bars on screen back when waybar was in the picture.
      exec-once = [
        "fcitx5 -d" # input method; not managed by systemd
      ];

      env = [
        "XCURSOR_SIZE,24"
        "HYPRCURSOR_SIZE,24"
        "NIXOS_OZONE_WL,1"
      ];

      general = {
        # roomier gaps and a thicker gradient border: this is what makes the floating
        # windows read as "designed" rather than cramped
        gaps_in = 5;
        gaps_out = 16;
        border_size = 3;
        "col.active_border" = "rgba(33ccffee) rgba(00ff99ee) 45deg";
        "col.inactive_border" = "rgba(595959aa)";
        layout = "dwindle";
        resize_on_border = true;
        allow_tearing = false;
      };

      decoration = {
        rounding = 10;
        active_opacity = 1.0;
        inactive_opacity = 0.97;
        blur = {
          enabled = true;
          size = 10;
          passes = 3;
          vibrancy = 0.2;
          new_optimizations = true;
        };
        shadow = {
          enabled = true;
          range = 12;
          render_power = 3;
        };
      };

      animations = {
        enabled = true;
        bezier = [
          "easeOutQuint, 0.23, 1, 0.32, 1"
          "easeInOutCubic, 0.65, 0.05, 0.36, 1"
        ];
        animation = [
          "windows, 1, 5, easeOutQuint"
          "windowsIn, 1, 4, easeOutQuint, popin 85%"
          "windowsOut, 1, 3, easeInOutCubic, popin 80%"
          "fade, 1, 6, easeOutQuint"
          "workspaces, 1, 5, easeOutQuint, slide"
        ];
      };

      dwindle = {
        preserve_split = true;
        smart_split = false;
      };

      master.new_status = "master";

      input = {
        kb_layout = "us";
        follow_mouse = 1;
        sensitivity = 0;
        touchpad = {
          natural_scroll = true;
          tap-to-click = true;
          disable_while_typing = true;
        };
      };

      # 3-finger horizontal swipe switches workspaces. Since Hyprland 0.51 the old
      # `gestures.workspace_swipe` switch is gone (it now errors with "config option
      # <gestures:workspace_swipe> does not exist"); gestures are declared one by one.
      gesture = "3, horizontal, workspace";

      misc = {
        force_default_wallpaper = 0;
        disable_hyprland_logo = true;
        disable_splash_rendering = true;
        focus_on_activate = true;
      };

      # Window rules, 0.53+ syntax: `match:<field> <regex>, <effect>`. The pre-0.53 form
      # ("float, class:^(pavucontrol)$") is rejected by Hyprland >= 0.53, and the effect
      # `suppressevent` was renamed `suppress_event`. `Hyprland --verify-config` (run in
      # CI) is what keeps this honest.
      windowrule = [
        "match:class ^(pavucontrol)$, float on"
        "match:title ^(btop)$, float on"
        "match:title ^(btop)$, size 1000 640"
        "match:class ^(nm-connection-editor)$, float on"
        "match:class ^(blueman-manager)$, float on"
        "match:title ^(Picture-in-Picture)$, float on"
        "match:class ^(pavucontrol)$, size 800 600"
        # Ghostty already draws its own 0.92 translucent background (see programs.ghostty),
        # so this only dims unfocused windows instead of stacking a second transparency.
        # Dots are written as [.] on purpose: home-manager's hyprlang renderer drops
        # backslashes, so com\.mitchellh\.ghostty came out as the looser com.mitchellh.ghostty.
        "match:class ^(com[.]mitchellh[.]ghostty)$, opacity 1.0 0.85"
        "match:class .*, suppress_event maximize"
      ];

      # With multiple monitors, use the real connector names, e.g.:
      # workspace = [ "1, monitor:DP-1, default:true" ];

      bind = [
        # basics: terminal is Super+T; Super+Return is fullscreen (see below).
        # Super+D / Super+Shift+D stay free for Ghostty's split panes.
        "$mod, T, exec, $terminal"
        "$mod, Q, killactive,"
        "$mod SHIFT, Q, exit,"
        # launcher moved to Alt+Space so Super+D can go to Ghostty
        "ALT, SPACE, exec, $menu"
        # file managers: yazi in the terminal, luciole (GUI, native Wayland) in a window
        "$mod, E, exec, $terminal -e yazi"
        "$mod SHIFT, E, exec, luciole"
        # resource monitor: btop is the only one installed (htop is gone); floating window,
        # see the windowrule below
        "$mod, B, exec, $terminal --title=btop -e btop"
        "$mod, V, togglefloating,"
        "$mod, P, pseudo,"
        # Super+J only *toggles* the direction used by the next window; it does not
        # create a split. These preselect an explicit side for the next window instead.
        "$mod, J, layoutmsg, togglesplit"
        "$mod SHIFT, H, layoutmsg, preselect l"
        "$mod SHIFT, L, layoutmsg, preselect r"
        "$mod SHIFT, K, layoutmsg, preselect u"
        "$mod SHIFT, J, layoutmsg, preselect d"
        "$mod, RETURN, fullscreen, 0"
        "$mod SHIFT, RETURN, fullscreen, 1"

        # focus
        "$mod, left, movefocus, l"
        "$mod, right, movefocus, r"
        "$mod, up, movefocus, u"
        "$mod, down, movefocus, d"
        "$mod, H, movefocus, l"
        "$mod, L, movefocus, r"
        "$mod, K, movefocus, u"

        # move windows
        "$mod SHIFT, left, movewindow, l"
        "$mod SHIFT, right, movewindow, r"
        "$mod SHIFT, up, movewindow, u"
        "$mod SHIFT, down, movewindow, d"

        # workspaces
        "$mod, 1, workspace, 1"
        "$mod, 2, workspace, 2"
        "$mod, 3, workspace, 3"
        "$mod, 4, workspace, 4"
        "$mod, 5, workspace, 5"
        "$mod, 6, workspace, 6"
        "$mod SHIFT, 1, movetoworkspace, 1"
        "$mod SHIFT, 2, movetoworkspace, 2"
        "$mod SHIFT, 3, movetoworkspace, 3"
        "$mod SHIFT, 4, movetoworkspace, 4"
        "$mod SHIFT, 5, movetoworkspace, 5"
        "$mod SHIFT, 6, movetoworkspace, 6"
        "$mod, mouse_down, workspace, e+1"
        "$mod, mouse_up, workspace, e-1"

        # screenshot / lock screen / clipboard
        # screenshots: region (with noctalia's annotation overlay) and whole screen
        "$mod, S, exec, noctalia msg screenshot-region"
        "$mod, A, exec, noctalia msg screenshot-fullscreen"
        "$mod, ESCAPE, exec, noctalia msg session lock"
        "$mod SHIFT, ESCAPE, exec, noctalia msg panel-toggle session-menu"
        "$mod, C, exec, noctalia msg panel-toggle clipboard"
        # input method toggle
        "$mod, SPACE, exec, fcitx5-remote -t"
      ];

      binde = [
        # volume / brightness
        ", XF86AudioRaiseVolume, exec, wpctl set-volume -l 1.4 @DEFAULT_AUDIO_SINK@ 5%+"
        ", XF86AudioLowerVolume, exec, wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"
        ", XF86AudioMute, exec, wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"
        ", XF86AudioPlay, exec, playerctl play-pause"
        ", XF86AudioNext, exec, playerctl next"
        ", XF86AudioPrev, exec, playerctl previous"
        ", XF86MonBrightnessUp, exec, brightnessctl -q s +10%"
        ", XF86MonBrightnessDown, exec, brightnessctl -q s 10%-"
      ];

      bindm = [
        "$mod, mouse:272, movewindow"
        "$mod, mouse:273, resizewindow"
      ];
    };
  };
}
