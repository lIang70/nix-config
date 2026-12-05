{
  pkgs,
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

    # Input method: fcitx5 + RIME (works well under Wayland/Hyprland).
    # `enable = true` + `type` is the post-24.11 spelling; the old `enable = "fcitx5"` string is
    # deprecated. fcitx5-rime already bundles rime-data, and fcitx5-with-addons brings
    # fcitx5-gtk / fcitx5-qt / fcitx5-configtool along on its own, so only rime is listed.
    # After the first login deploy a schema in fcitx5-configtool (Rime -> luna_pinyin etc.)
    # and toggle it with Ctrl+Space (fcitx5's default trigger).
    inputMethod = {
      enable = true;
      type = "fcitx5";
      # 雾凇拼音 (rime-ice) on top of the stock rime-data: fcitx5-rime takes its shared
      # data dir from rimeDataPkgs, so overriding it installs the schemas and the big
      # cn_dicts dictionaries system-wide. Selecting the schema is a *user* setting,
      # see the xdg.dataFile default.custom.yaml in home/l1ang70/default.nix.
      fcitx5.addons = with pkgs; [
        (fcitx5-rime.override {
          rimeDataPkgs = [
            rime-data
            rime-ice
          ];
        })
      ];
      fcitx5.waylandFrontend = true;
    };
  };

  # Candidate window theme. Under fcitx5, Rime's candidates are rendered by fcitx5's
  # Classic UI, so the fcitx5 theme (not a Rime schema) controls the look.
  # Catppuccin is the default; Material/Nord are installed so they can be previewed
  # from fcitx5-configtool without another rebuild.
  environment.systemPackages = [
    pkgs.catppuccin-fcitx5
    pkgs.fcitx5-material-color
    pkgs.fcitx5-nord
  ];

  # NixOS's default pathsToLink omits /share/fcitx5, so theme packages are installed
  # into the closure but never become visible to fcitx5 under /run/current-system.
  environment.pathsToLink = [ "/share/fcitx5" ];
}
