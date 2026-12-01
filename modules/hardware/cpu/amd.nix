# CPU capability: AMD (this host runs a Zen4 "Hawk Point" R7 PRO 8845HS).
# Machines with an Intel CPU import ../../modules/hardware/cpu/intel.nix instead.
{
  inputs,
  pkgs,
  lib,
  ...
}:
{
  imports = [ inputs.nixos-hardware.nixosModules.common-cpu-amd ];

  hardware.cpu.amd.updateMicrocode = true;

  # amd-pstate: the 8845HS uses EPP mode, where powersave means "balanced" under EPP
  powerManagement.cpuFreqGovernor = "powersave";
  services.power-profiles-daemon.enable = true;

  # If the 26.05 kernel misbehaves on this CPU, uncomment to use the latest one
  # boot.kernelPackages = pkgs.linuxPackages_latest;
}
