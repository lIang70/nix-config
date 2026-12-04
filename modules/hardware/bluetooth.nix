_: {
  hardware.bluetooth = {
    enable = true;
    # Keep the adapter powered after boot; with false, bluetooth.service is still
    # enabled but bluetoothctl reports Powered: no and the adapter stays off.
    powerOnBoot = true;
  };

  services.blueman.enable = true;
}
