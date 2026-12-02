# WARNING: placeholder file, regenerate it inside the VM before building.
#
# In the UTM/NixOS VM, with this repo checked out (e.g. ~/nix-config):
#   sudo nixos-generate-config --show-hardware-config \
#     > ~/nix-config/hosts/vm/hardware-configuration.nix
#
# Then:
#   sudo nixos-rebuild switch --flake ~/nix-config#vm
#
# The generated file replaces this entire throw. It has to be generated inside the VM:
# it describes that VM's disks (usually /dev/vda), not maco's NVMe.
throw ''
  hosts/vm/hardware-configuration.nix is still a placeholder.
  Inside the VM, run `sudo nixos-generate-config --show-hardware-config > hosts/vm/hardware-configuration.nix`
  and then rebuild.
''
