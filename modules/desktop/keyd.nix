{
  # CapsLock behaves like macOS: tap it to switch input methods, and use
  # Shift+CapsLock when the actual caps-lock toggle is needed.
  #
  # This lives at the evdev layer (keyd) instead of a Hyprland bind because
  # CapsLock is an XKB lock key: a compositor bind would fight the lock state.
  # keyd translates CapsLock into fcitx5's existing Ctrl+Space trigger, so no
  # root-run `fcitx5-remote` command is needed.
  services.keyd = {
    enable = true;

    keyboards.default = {
      ids = [ "*" ];

      settings = {
        # Tap CapsLock -> Ctrl+Space -> fcitx5 toggles the input method.
        main.capslock = "macro(C-space)";

        # Shift+CapsLock -> a real CapsLock key press. keyd releases Shift
        # around it so the lock toggles instead of becoming Shift+CapsLock.
        shift.capslock = "capslock";
      };
    };
  };
}
