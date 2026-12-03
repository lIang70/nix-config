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
      meson # the other common build system (meson + ninja)
      ninja
      pkg-config
      autoconf # still needed to generate configure scripts for older C projects
      lld # noticeably faster than GNU ld for Rust/C++ links
      # clangd (LSP), clang-format, clang-tidy and friends; gcc stays the default compiler.
      # Pair it with `bear` to generate compile_commands.json for clangd.
      clang-tools
      bear
      gdb
      shellcheck # keeps shell scripts honest, including the ones in this repo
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
      # git / GitHub
      gh
      git-lfs
      # docs: self-contained LaTeX engine (fetches its bundle on first run); pairs with
      # zathura for PDF preview
      tectonic
      # code / data tooling
      ast-grep
      buf
      jless
      tree-sitter # the CLI (`tree-sitter parse/query/test`); grammars are fetched on demand
      z3
      # containers / cluster
      kubectl
      lazydocker
      # packaging / release plumbing
      nsis # binaries: makensis / nsis, for Windows installers
      upx
      sshpass
      # agent CLIs (pi is the one driven from this repo; drop the line if unused)
      pi-coding-agent
      # provider-config switcher for Claude Code / Codex / Gemini / OpenCode / Pi.
      # Prebuilt static musl binary, packaged in pkgs/cc-switch-cli.
      (callPackage ../../pkgs/cc-switch-cli { })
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
