# Feature layer example: wrap a pile of configuration in one switch, so the host only needs
# my.dev.enable = true;
{
  config,
  inputs,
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
      # Zig compiler for the LazyVim zig extra / zls / neotest-zig. zls itself
      # comes from Mason; it still needs the compiler on PATH.
      zig
      shellcheck # keeps shell scripts honest, including the ones in this repo
      # Rust: rustup owns rustc/cargo and all toolchain components. Workspace projects use
      # rust-toolchain.toml pins, and purr-kit checks its MSRV with `cargo +<version> test`.
      # Do not add nixpkgs' rustc/cargo/rustfmt/clippy/rust-analyzer here: rustup provides
      # proxies under all those names, and two providers would conflict or shadow each other.
      # Toolchains live under $RUSTUP_HOME (see home/l1ang70/default.nix) and remain mutable
      # rustup state rather than Nix generations. Outside a pinned project, select a default
      # with `rustup default <version>`; install the LSP into a toolchain with
      # `rustup component add rust-analyzer` when needed. Take the newest rustup from the
      # nixpkgs-unstable pin (1.29.4 vs 1.29.3 on nixos-26.11).
      inputs."nixpkgs-unstable".legacyPackages.${pkgs.stdenv.hostPlatform.system}.rustup
      # cargo-deny: license / advisory / duplicate-dependency checks (`cargo deny check`).
      # This standalone Nix package does not add another compiler toolchain to PATH.
      cargo-deny
      openssl # headers for the many `*-sys` crates that link OpenSSL
      # scripting / services
      nodejs_22
      pnpm
      # JS/TS/Vue: node alone has no compiler or language tooling
      typescript # tsc + tsserver
      typescript-language-server # LSP used by nvim
      vue-language-server # Volar: .vue files (template + script + style)
      eslint # linter; the project decides which config it picks up
      prettier # formatter
      # Lua (this repo's nvim config and any nvim plugin work are Lua)
      lua5_4
      # top-level `luarocks` is built against lua 5.2; take the one from the 5.4 package set
      # so `lua` and `luarocks` agree
      lua5_4.pkgs.luarocks
      lua-language-server
      stylua # matches the stylua.toml in the neovim-config repo
      # Python: uv owns environments and packages; this adds the editor/CI layer.
      python3
      uv
      # ruff does format + lint in one binary, replacing black + isort + flake8.
      ruff
      # pyright: LSP for nvim plus a CLI type checker. mypy is the alternative;
      # install one, not both (pyright is also what LazyVim expects).
      pyright
      # Go: the go command already ships gofmt/vet/doc/test/mod; what it lacks is
      # the editor and debug layer.
      go
      gopls # LSP; the nvim config already has a gopls setup block waiting for it
      delve # dlv debugger, the Go counterpart of gdb/lldb
      golangci-lint # meta-linter: staticcheck/govet/errcheck/... behind one config
      # utilities
      # jq and neovim come from modules/core/nix.nix (they must exist even without my.dev)
      yq
      ripgrep
      fd
      fzf
      # nvim integrations: Snacks picker history, safe deletes, Mermaid renders
      sqlite
      trash-cli
      mermaid-cli
      tmux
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
      # sandboxing: purr-kit's `sandbox-bwrap` host spawns this binary, and it is useful on
      # its own for quick jails. No setuid wrapper is needed here: NixOS keeps unprivileged
      # user namespaces enabled, so the plain nixpkgs build works (checked with --unshare-all).
      bubblewrap
      # packaging / release plumbing
      nsis # binaries: makensis / nsis, for Windows installers
      upx
      sshpass
      # agent CLIs (pi is the one driven from this repo; drop the line if unused). Taken
      # from the upstream flake, because nixpkgs does not package pi at all. Bump it with
      # `nix flake update pi`; `pi update self` cannot work against a read-only /nix/store.
      inputs.pi.packages.${pkgs.stdenv.hostPlatform.system}.pi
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
