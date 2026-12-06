{
  description = "l1ang70's NixOS configuration - AOOSTAR MACO (R7 PRO 8845HS) + Hyprland";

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

    # My Neovim setup (LazyVim, plain Lua). It is not a flake - just a config repo - so it
    # is pulled in as a plain source tree and symlinked to ~/.config/nvim
    neovim-config = {
      url = "github:lIang70/neovim-config";
      flake = false;
    };

    # Luciole, the native Wayland file manager from the Noctalia project. Upstream ships
    # and maintains its own nix package (targeting nixpkgs-unstable), so it is consumed as a
    # flake input instead of being repackaged here.
    luciole.url = "github:noctalia-dev/luciole";

    # Pi coding agent. nixpkgs lags upstream releases: 26.11 ships 1.6.0 while upstream is
    # on 1.8.0. Upstream maintains its own Nix package, so follow its `stable` branch and
    # build it against this repo's nixpkgs instead of pulling a second copy.
    pi = {
      url = "github:earendil-works/pi/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # AI plan usage monitor. Not in nixpkgs, but upstream ships a flake and its own
    # Nix package. Keep upstream's pinned nixpkgs: following 26.11 made the build
    # link against a missing `-lsqlite3`; upstream's 26.05 package builds cleanly.
    ai-usagebar.url = "github:akitaonrails/ai-usagebar";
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

      formatter.x86_64-linux = pkgs.nixfmt-rfc-style;

    };
}
