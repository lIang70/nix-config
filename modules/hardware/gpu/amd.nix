# GPU capability: AMD Radeon 780M (gfx1103, RDNA3) via the generic amdgpu stack.
# Machines with an NVIDIA card import ../../modules/hardware/gpu/nvidia.nix instead.
{
  inputs,
  pkgs,
  lib,
  ...
}:
{
  imports = [ inputs.nixos-hardware.nixosModules.common-gpu-amd ];

  # Mesa / Vulkan / 32-bit graphics stack
  hardware.graphics = {
    enable = true;
    enable32Bit = true; # needed by Steam, Wine and some Electron apps
    extraPackages = with pkgs; [
      libva-vdpau-driver
      libvdpau-va-gl
    ];
    extraPackages32 = with pkgs.pkgsi686Linux; [
      libva-vdpau-driver
      libvdpau-va-gl
    ];
  };

  # Hardware video decode (VA-API) is granted by the `video`/`render` groups, which the user
  # module adds - without them browsers quietly fall back to software decoding.

  # Fan/temperature and Vulkan inspection tooling
  environment.systemPackages = with pkgs; [
    vulkan-tools
    radeontop
    nvtopPackages.amd
  ];
}
