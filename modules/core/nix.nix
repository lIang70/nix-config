{
  pkgs,
  inputs,
  ...
}:
{
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
    trusted-users = [
      "root"
      "@wheel"
    ];

    # Mirrors/accelerators. ustc is a reverse proxy for cache.nixos.org and uses the same
    # signing keys, so there is no need to (and you must not) override
    # trusted-public-keys. If ustc is slow from where you are, try
    #   https://mirror.sjtu.edu.cn/nix-channels/store
    #   https://mirrors.tuna.tsinghua.edu.cn/nix-channels/store
    substituters = [
      "https://mirrors.ustc.edu.cn/nix-channels/store"
      "https://cache.nixos.org"
    ];
    connect-timeout = 10;
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  # Steam / drivers / fonts and many other packages are unfree
  nixpkgs.config.allowUnfree = true;

  environment.systemPackages = with pkgs; [
    # base system tools: available even if my.dev is off, so the machine stays usable
    git
    curl
    wget
    # Neovim 0.13.0 from the unstable pin; 26.11 still ships 0.12.7.
    inputs."nixpkgs-unstable".legacyPackages.${pkgs.stdenv.hostPlatform.system}.neovim
    unzip
    zip
    file
    btop # the only process/resource monitor; htop is not installed
    jq
    pciutils
    usbutils
    lshw
    lm_sensors
  ];
}
