# Proxy client (Clash Meta / mihomo core) as a systemd-integrated desktop app.
# The mihomo core and the privileged helper are already linked into the package
# (verge-mihomo / clash-verge-service), so neither `mihomo` nor `clash-verge-rev`
# needs to be listed in the user package list.
_: {
  programs.clash-verge = {
    enable = true;
    # Service mode runs clash-verge-service as a hardened systemd unit, which is what
    # TUN / system-proxy needs. The alternative `tunMode = true` only sets file
    # capabilities on the GUI and, as nixpkgs notes, breaks DNS in that mode.
    serviceMode = true;
    autoStart = true;
    # Anyone in `users` may talk to the service socket. Single-user machine, so the
    # default is fine; narrow it to a dedicated group if that ever changes.
    group = "users";
  };
}
