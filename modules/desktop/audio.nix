{
  pkgs,
  lib,
  ...
}:
{
  services.pipewire = {
    enable = true;
    alsa = {
      enable = true;
      support32Bit = true;
    };
    pulse.enable = true;
    wireplumber.enable = true;
  };

  # Mutually exclusive with pipewire and off by default; spelled out to prevent accidents
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;

  # Audio DSP firmware for AMD Phoenix/Hawk Point - required when sound or the
  # microphone misbehaves
  hardware.firmware = [ pkgs.sof-firmware ];

  environment.systemPackages = with pkgs; [
    alsa-utils
    pavucontrol
  ];
}
