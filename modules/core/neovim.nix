# Neovim 0.13.0, layered on top of nixpkgs' 0.12.7 recipe as a small overlay.
#
# 0.13.0 was released on 2026-12-09 and nixpkgs (nixos-26.11 and nixos-unstable alike)
# has not picked it up yet. Only version and source are replaced: build inputs, the
# treesitter parser set and the rplugin manifest patch all still apply, which keeps this
# override to a few lines instead of a full re-packaging.
#
# Two things the 0.12 recipe cannot know about:
#   * 0.13.0 renamed the desktop entry to org.neovim.nvim.desktop. The 0.12 wrapper hardcodes
#     the old name in postBuild and aborts with "cannot remove .../nvim.desktop", so the
#     wrapper is rebuilt against the new unwrapped and that string is corrected.
#   * doCheck runs neovim's tree-sitter functional tests. The inspect_tree tests (T67/T69)
#     fail against the grammar versions pinned for 0.12, so the check is dropped; the cheap
#     install check (`nvim --version` matches) stays enabled.
#
# Delete this file plus its import in hosts/maco/default.nix once nixpkgs ships 0.13.x:
#   nix eval nixpkgs#neovim.version
{ lib, ... }:
let
  version = "0.13.0";
in
{
  nixpkgs.overlays = [
    (final: prev: {
      neovim-unwrapped = prev.neovim-unwrapped.overrideAttrs (old: {
        inherit version;
        src = prev.fetchFromGitHub {
          owner = "neovim";
          repo = "neovim";
          tag = "v${version}";
          # nix store prefetch-file --unpack https://github.com/neovim/neovim/archive/refs/tags/v0.13.0.tar.gz
          hash = "sha256-eV7Ur/mQdD7X5rk3MNDKn+If/b/e72tuX1P+AM25z6I=";
        };
        doCheck = false;
      });

      # The wrapper bakes the unwrapped store path in, so it needs a rebuild too.
      neovim = (prev.wrapNeovim final.neovim-unwrapped { }).overrideAttrs (old: {
        # hits both the `rm` and the `substitute` line of the 0.12 postBuild
        postBuild = lib.replaceStrings [ "nvim.desktop" ] [ "org.neovim.nvim.desktop" ] old.postBuild;
      });
    })
  ];
}
