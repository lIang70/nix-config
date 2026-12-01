# Networking that every machine gets (NetworkManager + CLI tooling).
# NIC-specific tuning belongs in a sibling module; for this box the only quirk is the
# i226-V ASPM workaround below.
{
  pkgs,
  lib,
  ...
}:
{
  networking.networkmanager.enable = true;

  # MACO has 2x Intel i226-V 2.5GbE. That chip has a well-known ASPM problem (traffic
  # suddenly stops with "no link"); if you hit it, uncomment the following (at the cost of
  # slightly higher idle power):
  # boot.kernelParams = [ "pcie_aspm=off" ];

  environment.systemPackages = with pkgs; [
    ethtool
    networkmanagerapplet # network tray in waybar
    iw
  ];

  # The WiFi 6 card varies by batch. Confirm the model before tuning anything:
  #   lspci -nn | grep -i net
  # The two common ones, both driven/firmwared by 26.05:
  #   MediaTek MT7921/MT7922 -> mt7921e
  #   Intel AX200/AX210      -> iwlwifi
  # If WiFi sees no networks, check whether firmware was stripped (unfree is enabled).
}
