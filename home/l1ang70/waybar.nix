# Waybar in the "one pill per module" style: the bar itself is transparent and every
# module draws its own rounded background. Colours are Catppuccin Mocha so they match
# Ghostty, the Hyprland border gradient and the wallpaper.
{
  pkgs,
  ...
}:
let
  # Waybar custom modules cannot map a plain "1"/"2" to text on their own, so do it in a
  # tiny script and hand waybar JSON (text/class/tooltip).
  imeIndicator = pkgs.writeShellScript "waybar-ime" ''
    state="$(${pkgs.fcitx5}/bin/fcitx5-remote 2>/dev/null || true)"
    if [ "$state" = "2" ]; then
      printf '{"text":"中","class":"on","tooltip":"fcitx5: 中文输入"}'
    else
      printf '{"text":"A","class":"off","tooltip":"fcitx5: 英文输入"}'
    fi
  '';
in
{
  programs.waybar = {
    enable = true;
    systemd.enable = true;

    settings = [
      {
        layer = "top";
        position = "top";
        height = 34;
        # the pills carry their own margin, so the bar does not need any spacing
        spacing = 0;
        margin = "6 8 0 8";
        modules-left = [
          "hyprland/workspaces"
          "hyprland/submap"
          "hyprland/window"
        ];
        modules-center = [ "clock" ];
        modules-right = [
          "custom/ime"
          "tray"
          "pulseaudio"
          "network"
          "cpu"
          "memory"
          "temperature"
          "custom/power"
        ];

        "hyprland/workspaces" = {
          format = "{name}";
          on-click = "activate";
          all-outputs = true;
          persistent-workspaces = {
            "1" = [ ];
            "2" = [ ];
            "3" = [ ];
            "4" = [ ];
            "5" = [ ];
          };
        };

        "hyprland/window" = {
          format = "{title}";
          max-length = 48;
          separate-outputs = true;
        };

        clock = {
          format = "{:%H:%M  %d/%m}";
          tooltip-format = "<tt>{calendar}</tt>";
          calendar = {
            format = {
              today = "<span color='#89b4fa'><b>{}</b></span>";
            };
          };
        };

        cpu = {
          format = " {usage}%";
          interval = 2;
        };

        memory = {
          format = " {used:0.1f}G";
          interval = 5;
        };

        temperature = {
          format = " {temperatureC}°C";
          critical-threshold = 85;
          format-critical = " {temperatureC}°C";
        };

        network = {
          format-wifi = " {essid}";
          format-ethernet = " {ifname}";
          format-disconnected = " offline";
          tooltip-format = "{ifname}\n{ipaddr}/{cidr}\n{bandwidthUpBits} ↑ {bandwidthDownBits} ↓";
          on-click = "nm-connection-editor";
        };

        pulseaudio = {
          format = " {volume}%";
          format-muted = " muted";
          on-click = "pavucontrol";
        };

        tray = {
          icon-size = 16;
          spacing = 8;
        };

        # Input method state, and the VM-friendly way to toggle fcitx5 without a Super
        # chord (on a Mac host Cmd+Space belongs to Spotlight and never reaches the guest).
        # Left click toggles, right click only activates the input method.
        "custom/ime" = {
          exec = "${imeIndicator}";
          return-type = "json";
          interval = 1;
          tooltip = true;
          on-click = "${pkgs.fcitx5}/bin/fcitx5-remote -t";
          on-click-right = "${pkgs.fcitx5}/bin/fcitx5-remote -o";
        };

        "custom/power" = {
          format = "";
          tooltip = false;
          on-click = "wlogout --protocol layer-shell -b 4 -T 300 -B 300";
        };
      }
    ];

    style = ''
      * {
        font-family: "Maple Mono NF CN", "Nerd Fonts Symbol", "Noto Sans CJK SC", sans-serif;
        font-size: 13px;
        font-weight: 600;
        border: none;
        border-radius: 0;
        min-height: 0;
      }

      /* the bar is invisible; only the pills are drawn */
      window#waybar {
        background: transparent;
        color: #cdd6f4;
      }

      window#waybar.hidden {
        opacity: 0.2;
      }

      /* one pill per module */
      #workspaces,
      #window,
      #submap,
      #clock,
      #cpu,
      #memory,
      #temperature,
      #network,
      #pulseaudio,
      #tray,
      #custom-power {
        background: rgba(30, 30, 46, 0.88);
        border-radius: 12px;
        margin: 0 4px;
        padding: 0 12px;
      }

      #workspaces {
        padding: 0 4px;
      }

      #workspaces button {
        padding: 0 8px;
        margin: 3px 2px;
        border-radius: 9px;
        color: #a6adc8;
        background: transparent;
      }

      #workspaces button:hover {
        background: #313244;
        color: #cdd6f4;
      }

      #workspaces button.active {
        background: #89b4fa;
        color: #1e1e2e;
      }

      #workspaces button.urgent {
        background: #f38ba8;
        color: #1e1e2e;
      }

      #window {
        color: #a6adc8;
      }

      #clock {
        color: #cdd6f4;
        font-weight: 700;
      }

      #cpu {
        color: #f9e2af;
      }

      #memory {
        color: #cba6f7;
      }

      #temperature {
        color: #fab387;
      }

      #temperature.critical {
        color: #f38ba8;
      }

      #network {
        color: #89b4fa;
      }

      #pulseaudio {
        color: #94e2d5;
      }

      #pulseaudio.muted {
        color: #6c7086;
      }

      #custom-power {
        color: #f38ba8;
        font-size: 15px;
      }

      #custom-ime {
        color: #6c7086;
        padding: 0 10px;
      }

      #custom-ime.on {
        color: #89b4fa;
      }

      tooltip {
        background: #181825;
        border: 1px solid #45475a;
        border-radius: 10px;
      }

      tooltip label {
        color: #cdd6f4;
      }
    '';
  };
}
