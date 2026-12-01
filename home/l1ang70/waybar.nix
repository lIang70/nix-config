{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.waybar = {
    enable = true;
    systemd.enable = true;

    settings = [
      {
        layer = "top";
        position = "top";
        height = 36;
        spacing = 6;
        margin = "0";
        modules-left = [
          "hyprland/workspaces"
          "hyprland/submap"
          "hyprland/window"
        ];
        modules-center = [ "clock" ];
        modules-right = [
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
        };

        "hyprland/window" = {
          max-length = 60;
          separate-outputs = true;
        };

        clock = {
          format = "{:%Y-%m-%d %H:%M}";
          tooltip-format = "<tt>{calendar}</tt>";
          calendar = {
            format = {
              today = "<span color='#ff6699'><b>{}</b></span>";
            };
          };
        };

        cpu = {
          format = "CPU {usage}%";
          interval = 2;
        };

        memory = {
          format = "RAM {used:0.1f}G";
          interval = 5;
        };

        temperature = {
          format = "{temperatureC}°C";
          critical-threshold = 90;
          format-critical = "{temperatureC}°C";
        };

        network = {
          format-wifi = "{essid} ({signalStrength}%)";
          format-ethernet = "{ifname}";
          format-disconnected = "disconnected";
          tooltip-format = "{ifname}\n{ipaddr}/{cidr}\n{bandwidthUpBits} ↑ {bandwidthDownBits} ↓";
          on-click = "nm-connection-editor";
        };

        pulseaudio = {
          format = "VOL {volume}%";
          format-muted = "muted";
          on-click = "pavucontrol";
        };

        tray = {
          icon-size = 18;
          spacing = 8;
        };

        "custom/power" = {
          format = "⏻";
          tooltip = false;
          on-click = "wlogout --protocol layer-shell -b 4 -T 300 -B 300";
        };
      }
    ];

    style = ''
      * {
        font-family: "JetBrainsMono Nerd Font", "Noto Sans CJK SC", sans-serif;
        font-size: 13px;
        border: none;
        border-radius: 0;
        min-height: 0;
      }

      window#waybar {
        background: rgba(20, 20, 26, 0.85);
        color: #e4e4e7;
      }

      #workspaces button {
        padding: 0 8px;
        color: #a1a1aa;
        background: transparent;
      }

      #workspaces button.active {
        color: #33ccff;
        box-shadow: inset 0 -2px 0 #33ccff;
      }

      #workspaces button.urgent {
        color: #ff6699;
      }

      #clock,
      #cpu,
      #memory,
      #temperature,
      #network,
      #pulseaudio,
      #tray,
      #custom-power {
        padding: 0 10px;
      }

      #temperature.critical {
        color: #ff6699;
      }

      #custom-power {
        color: #ff6699;
        font-size: 15px;
      }
    '';
  };
}
