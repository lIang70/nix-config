{
  description = "l1ang70's NixOS configuration - AOOSTAR MACO (R7 PRO 8845HS) + Hyprland";

  inputs = {
    # Switch this line to github:NixOS/nixpkgs/nixos-unstable to track unstable
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Generic hardware modules per machine/platform (CPU power management, GPUs, ...)
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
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

      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-rfc-style;
    };
}
