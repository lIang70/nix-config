{
  pkgs,
  inputs,
  ...
}:
{
  time.timeZone = "Asia/Shanghai";

  # English (US) is the system default, so tool output and error messages stay in English.
  # The zh_CN settings below still drive anything that formats data (dates, numbers,
  # paper sizes), which keeps local conventions intact.
  i18n = {
    defaultLocale = "en_US.UTF-8";
    extraLocaleSettings = {
      LC_ADDRESS = "zh_CN.UTF-8";
      LC_IDENTIFICATION = "zh_CN.UTF-8";
      LC_MEASUREMENT = "zh_CN.UTF-8";
      LC_MONETARY = "zh_CN.UTF-8";
      LC_NAME = "zh_CN.UTF-8";
      LC_NUMERIC = "zh_CN.UTF-8";
      LC_PAPER = "zh_CN.UTF-8";
      LC_TELEPHONE = "zh_CN.UTF-8";
      LC_TIME = "zh_CN.UTF-8";
    };

    # Input method: fcitx5 + WowType (works well under Wayland/Hyprland).
    # `enable = true` + `type` is the post-24.11 spelling; the old `enable = "fcitx5"` string is
    # deprecated. fcitx5-with-addons brings fcitx5-gtk / fcitx5-qt / fcitx5-configtool along
    # on its own; the only addon needed is WowType.
    # Ctrl+Space (and keyd's CapsLock tap) toggles the fcitx5 input method group.
    inputMethod = {
      enable = true;
      type = "fcitx5";
      # WowType is an fcitx5 addon (not a Rime frontend): the flake package bundles the
      # engine, rime-ice-derived lexicon, language models, settings GUI and fcitx5 themes.
      # It is built against this repo's nixpkgs, so its ABI matches the system fcitx5.
      fcitx5 = {
        addons = [
          inputs.wowtype.packages.${pkgs.stdenv.hostPlatform.system}.default
        ];
        waylandFrontend = true;
        # WowType toggles Chinese/English (and translation) on a single Shift, but fcitx5
        # defaults to grabbing Left Shift as its temporary trigger first. Emptying it hands
        # Shift to WowType; CapsLock -> Ctrl+Space still switches the input method.
        # Like the profile below, this is a system-wide /etc/xdg default: the user-writable
        # ~/.config/fcitx5/config takes precedence as soon as fcitx5/WowType saves one.
        settings = {
          globalOptions = {
            Hotkey.AltTriggerKeys = "";
            # Jump to the previous/next candidate with [ and ]. These are fcitx5's global
            # candidate hotkeys; WowType maps them to its candidate cursor (crossing pages),
            # while normal [ ] punctuation still works when there is no composition.
            "Hotkey/PrevCandidate"."0" = "bracketleft";
            "Hotkey/NextCandidate"."0" = "bracketright";
          };

          # fcitx5's input method list. It is written to /etc/xdg/fcitx5/profile, not
          # ~/.config/fcitx5/profile, so the user config directory stays writable for WowType's
          # settings GUI. WowType has to be *in* the group for it to be switchable; its fcitx5
          # unique name is `wowtype` (share/fcitx5/inputmethod/wowtype.conf).
          inputMethod = {
            "Groups/0" = {
              Name = "Default";
              "Default Layout" = "us";
              DefaultIM = "wowtype";
            };
            "Groups/0/Items/0" = {
              Name = "keyboard-us";
              Layout = "";
            };
            "Groups/0/Items/1" = {
              Name = "wowtype";
              Layout = "";
            };
            GroupOrder."0" = "Default";
          };
        };
      };
    };
  };

  # NixOS's default pathsToLink omits /share/fcitx5, so addon themes/input methods installed
  # in the closure would never become visible to fcitx5 under /run/current-system. WowType
  # installs its wowtype / wowtype-dark Classic UI themes under share/fcitx5/themes.
  environment.pathsToLink = [ "/share/fcitx5" ];
}
