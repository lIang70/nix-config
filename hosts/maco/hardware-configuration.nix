# WARNING: placeholder file, regenerate it on the machine before building.
#
# On a NixOS system that is already installed (or being installed), run:
#   sudo nixos-generate-config --show-hardware-config \
#     > ~/nix-config/hosts/maco/hardware-configuration.nix
#
# Or while installing (from the ISO, with the disk mounted at /mnt):
#   sudo nixos-generate-config --root /mnt
#   cp /mnt/etc/nixos/hardware-configuration.nix ~/nix-config/hosts/maco/
#
# The generated file replaces this entire throw.
throw ''
  hosts/maco/hardware-configuration.nix is still a placeholder.
  On that machine, run `sudo nixos-generate-config --show-hardware-config > hosts/maco/hardware-configuration.nix`
  and then build again.
''
