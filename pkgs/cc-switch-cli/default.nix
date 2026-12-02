# cc-switch-cli: the CLI counterpart of cc-switch — manages provider configs for
# Claude Code, Codex, Gemini CLI, OpenCode, Hermes, OpenClaw and **Pi** from a TUI or as
# scriptable commands (`cc-switch --app pi provider list`).
#
# Upstream ships prebuilt static (musl) Linux binaries for x86_64 and aarch64, so there is
# nothing to build or patch: the musl build has no interpreter or glibc to fix up, which is
# exactly what a Nix store wants.
{
  lib,
  stdenv,
  fetchurl,
}:
let
  pname = "cc-switch-cli";
  version = "5.11.4";

  assetArch = if stdenv.hostPlatform.isAarch64 then "arm64" else "x64";

  src = fetchurl {
    url = "https://github.com/SaladDay/cc-switch-cli/releases/download/v${version}/cc-switch-cli-v${version}-linux-${assetArch}-musl.tar.gz";
    hash =
      if stdenv.hostPlatform.isAarch64 then
        "sha256-6h7mfEyacjg6lfnOG5fRO56n1fHoluFquiwZmbfHf+w="
      else
        "sha256-AnqMaLHuhRI+3pZr504bCOv7K5niVJ41wbwma6n6MZE=";
  };
in
stdenv.mkDerivation {
  inherit pname version src;

  # The tarball holds a single file at the top level and no directory at all, which stdenv's
  # unpackPhase rejects unless we point sourceRoot at the unpack dir itself.
  sourceRoot = ".";

  # The file is not executable in the archive either
  installPhase = ''
    install -Dm755 cc-switch $out/bin/cc-switch
  '';

  meta = {
    description = "CLI/TUI manager for Claude Code, Codex, Gemini CLI, OpenCode and Pi providers";
    homepage = "https://github.com/SaladDay/cc-switch-cli";
    license = lib.licenses.mit;
    mainProgram = "cc-switch";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
