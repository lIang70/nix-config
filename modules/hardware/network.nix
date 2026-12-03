# Networking that every machine gets (NetworkManager + CLI tooling + firmware).
# NIC-specific tuning belongs in a sibling module; the only global bits are the firmware
# requirement and the i226-V ASPM workaround below.
{
  pkgs,
  ...
}:
{
  networking.networkmanager.enable = true;

  # The DHCP-provided DNS (the router) intermittently stops answering, and glibc
  # then waits 5-10s per lookup before falling back. That shows up as random
  # stalls in Noctalia/git/curl. Put public resolvers first; the DHCP ones stay
  # after them as a fallback.
  networking.networkmanager.insertNameservers = [
    "119.29.29.29"
    "223.5.5.5"
  ];

  # WiFi and Bluetooth both need firmware from linux-firmware, which nixpkgs leaves out by
  # default (hardware.enableAllFirmware defaults to false). nixpkgs.config.allowUnfree does
  # NOT cover this: that only unlocks unfree packages, not blobs shipped in hardware.firmware.
  # Without it the card shows up in lspci but never comes up, and dmesg says
  # "Direct firmware load for iwlwifi-*.ucode failed" (or mt7921_*.bin).
  hardware.enableRedistributableFirmware = true;

  # MACO has 2x Intel i226-V 2.5GbE. That chip has a well-known ASPM problem (traffic
  # suddenly stops with "no link"); if you hit it, uncomment the following (at the cost of
  # slightly higher idle power):
  # boot.kernelParams = [ "pcie_aspm=off" ];

  environment.systemPackages = with pkgs; [
    ethtool
    networkmanagerapplet # network tray in the Noctalia bar
    iw
  ];

  # The WiFi 6 card varies by batch. Confirm the model before tuning anything:
  #   lspci -nn | grep -i net
  # The candidates, all driven and firmwared by 26.05 (needs the firmware line above):
  #   MediaTek MT7921/MT7922 -> mt7921e
  #   Intel AX200 (cc-a0)    -> iwlwifi, kernel 5.1+  : 2.4/5GHz, BT 5.2
  #   Intel AX210 (ty-a0)    -> iwlwifi, kernel 5.10+ : adds 6GHz and BT 5.3
  # AX200 vs AX210 is a wash on 5GHz (both 2402Mbps, 2x2/160MHz); the 6GHz band only pays
  # off where regulators allow it (not in CN) and the AP does WPA3. Never swap in an
  # AX201/AX211: those are CNVio2 and do not work on this AMD board at all.

  # If the link drops and dmesg shows "no link" or iwlwifi firmware restarts, it is the same
  # PCIe power management story as the i226-V above; this knob is per-driver and cheaper:
  # boot.extraModprobeConfig = "options iwlwifi power_save=0";
}
