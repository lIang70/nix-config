# Feature layer example: wrap a pile of configuration in one switch, so the host only needs
# my.dev.enable = true;
{
  config,
  lib,
  pkgs,
  ...
}:
{
  options.my.dev.enable = lib.mkEnableOption "development toolchain (C/C++, Rust, Node, Python, Go, Docker)";

  config = lib.mkIf config.my.dev.enable {
    environment.systemPackages = with pkgs; [
      # C / C++
      gcc
      gnumake
      cmake
      pkg-config
      # Rust: stable toolchain as shipped by nixpkgs. Need a pinned version or nightly?
      # Use fenix / rust-overlay inside a devshell instead of changing this list.
      rustc
      cargo
      rust-analyzer
      rustfmt
      clippy
      openssl # headers for the many `*-sys` crates that link OpenSSL
      # scripting / services
      nodejs_22
      pnpm
      python3
      uv
      go
      # utilities
      jq
      yq
      ripgrep
      fd
      fzf
      tmux
      neovim
      direnv
      nix-direnv
      # containers
      docker-compose
      distrobox
    ];

    # Docker, not podman. The module installs the daemon and the `docker` CLI; group
    # membership is granted in modules/core/users.nix so `docker` works without sudo.
    virtualisation.docker = {
      enable = true;
      enableOnBoot = true;
      autoPrune.enable = true; # weekly `docker system prune`, keeps disks sane
    };

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    programs.nix-ld.enable = true; # run prebuilt binaries that were not packaged with Nix
  };
}
