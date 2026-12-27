{
  description = "l1ang70's NixOS + Hyprland desktop, declaratively - flake, home-manager, Noctalia, Catppuccin Mocha";

  inputs = {
    # Switch this line to github:NixOS/nixpkgs/nixos-unstable to track unstable
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";

    # Generic hardware modules per machine/platform (CPU power management, GPUs, ...)
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      # follows is mandatory here, otherwise there are two nixpkgs and HM drifts away
      # from the system version
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Luciole, the native Wayland file manager from the Noctalia project. Upstream ships
    # and maintains its own nix package (targeting nixpkgs-unstable), so it is consumed as a
    # flake input instead of being repackaged here.
    luciole.url = "github:noctalia-dev/luciole";

    # Second nixpkgs pin, used for packages 26.11 lags behind on: Neovim (0.13.0 vs
    # 0.12.7), the Noctalia shell and greeter (5.8.0 / 1.7.3 vs 5.6.0 / 1.7.1) and the
    # ArtCraft office apps (wordcraft 0.21.0, gridcraft 0.20.0, deckcraft 0.20.0,
    # photocraft 0.24.6). home/l1ang70/default.nix reads most of them through `craftPkgs`,
    # modules/core/nix.nix takes Neovim from it, and the greeter module uses the same pin
    # for its package. It deliberately does not follow `nixpkgs` - the newer recipe is the
    # point. Both sides come from cache.nixos.org, so this costs a download, not a rebuild.
    # `nix flake update nixpkgs-unstable` is the upgrade path.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Pi coding agent. nixpkgs does not package it at all (checked 2026-12: no `pi`
    # attribute in nixos-26.11, nixos-unstable or master), while upstream maintains its own
    # Nix package. Follow its `stable` branch and build it against this repo's nixpkgs
    # instead of pulling a second copy; `nix flake update pi` is the upgrade path.
    pi = {
      url = "github:earendil-works/pi/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # WowType: fcitx5 pinyin input method with a WeChat-style engine, bundled rime-ice
    # data, language models and its own settings GUI. Upstream maintains a flake package;
    # build it against this repo's nixpkgs so the addon matches the system fcitx5 ABI.
    # Track main instead of `release` for now: as of v0.7.18 the release branch's
    # nix/package.nix still pins the 2026.11.11.8 lexicon, while main has the follow-up
    # 2026.12.04.8 data update merged right after the tag. Point this back to
    # `github:Gloridust/WowType/release` once a newer tag includes it. `nix flake update
    # wowtype` is the upgrade path; NixOS only shows an update notice, it never self-installs.
    wowtype = {
      url = "github:Gloridust/WowType";
      inputs.nixpkgs.follows = "nixpkgs";
    };

  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # Machine facts as plain data. Modules branch on these with lib.mkIf / lib.optional
      # (never on probed hardware - that would break evaluation in CI and on remote
      # builders). Add one attrset per machine when a second host appears.
      hostFacts = {
        name = "maco";
        laptop = false;
        cpu = "amd";
        gpu = "amd";
      };

      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      nixosConfigurations.maco = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs hostFacts; };
        modules = [
          # Host layer: assembly list + this machine's hardware capabilities
          ./hosts/maco

          # Bring home-manager into the system layer
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "bak";
              extraSpecialArgs = { inherit inputs hostFacts; };
            };
          }
        ];
      };

      formatter.x86_64-linux = pkgs.nixfmt;

    };
}
