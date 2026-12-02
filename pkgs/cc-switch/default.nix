# cc-switch: GUI for switching Claude Code / Codex / Gemini CLI providers (Tauri, MIT).
#
# Not in nixpkgs, and building a Tauri app from source here would mean pinning node, pnpm,
# rust and webkit by hand. Upstream ships proper AppImages for both x86_64 and aarch64
# instead, so wrap those: same binary upstream tests, no compile step, and it works on the
# Intel mini PC and on the aarch64 VM.
{
  lib,
  appimageTools,
  fetchurl,
  stdenv,
}:
let
  pname = "cc-switch";
  version = "4.0.47";

  # Upstream release assets are named ...-Linux-x86_64.AppImage / ...-Linux-arm64.AppImage
  assetArch = if stdenv.hostPlatform.isAarch64 then "arm64" else "x86_64";

  src = fetchurl {
    url = "https://github.com/farion1231/cc-switch/releases/download/v${version}/CC-Switch-v${version}-Linux-${assetArch}.AppImage";
    hash =
      if stdenv.hostPlatform.isAarch64 then
        "sha256-o2XQ4wRK37IT52V8skXHJZHkLtWvgzI0KRk3QnI4Qyc="
      else
        "sha256-sX7wnGyoFNhQ9oV+S2akkAmJrXD7zmjdHSBIQs9Hrt4=";
  };

  appimageContents = appimageTools.extractType2 { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraInstallCommands = ''
    install -Dm444 ${appimageContents}/cc-switch.desktop $out/share/applications/cc-switch.desktop
    install -Dm444 ${appimageContents}/cc-switch.png \
      $out/share/icons/hicolor/128x128/apps/cc-switch.png

    # The AppImage's Exec relies on PATH; point it at the wrapper so the launcher cannot pick
    # up something else. The file *name* is load-bearing: on Wayland the compositor resolves
    # the window icon through <app_id>.desktop.
    substituteInPlace $out/share/applications/cc-switch.desktop \
      --replace-fail "Exec=cc-switch" "Exec=$out/bin/cc-switch"
  '';

  meta = {
    description = "All-in-One assistant for Claude Code, Codex and Gemini CLI providers";
    homepage = "https://github.com/farion1231/cc-switch";
    license = lib.licenses.mit;
    mainProgram = "cc-switch";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
