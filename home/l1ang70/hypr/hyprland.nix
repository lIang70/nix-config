# Hyprland configuration entry point.
#
# Hyprland 0.57 dropped hyprlang and only reads Lua. The actual configuration lives in
# ./hyprland.lua; home-manager generates ~/.config/hypr/hyprland.lua (with the UWSM/systemd
# startup hook) and loads the extra file through `require`.
{ lib, ... }:
{
  # Remove the old home-manager-generated hyprland.conf. It is a read-only store symlink
  # and Hyprland 0.57 cannot parse it any more. A hand-written file is left alone.
  home.activation.removeStaleHyprlandConf = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    stale="$HOME/.config/hypr/hyprland.conf"
    if [ -L "$stale" ] && readlink "$stale" | grep -q '^/nix/store/'; then
      run rm -f "$stale"
    fi
  '';

  wayland.windowManager.hyprland = {
    enable = true;
    configType = "lua";
    systemd.enable = true;

    # `10-user-config` is loaded after the generated startup hook.
    extraLuaFiles."10-user-config" = {
      content = ./hyprland.lua;
      autoLoad = true;
    };
  };
}
