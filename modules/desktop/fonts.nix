{
  pkgs,
  lib,
  ...
}:
{
  fonts = {
    enableDefaultPackages = true;
    packages = with pkgs; [
      # The typeface the whole system is styled around: Maple Mono with Nerd Font icons
      # and Chinese glyphs, so terminal, UI and CJK text share one font.
      # Not in nixpkgs as a single attr: maple-mono.NF-CN is the "Maple Mono NF CN" variant.
      maple-mono.NF-CN
      noto-fonts
      noto-fonts-cjk-sans
      noto-fonts-cjk-serif
      noto-fonts-color-emoji
      liberation_ttf
      dejavu_fonts
      jetbrains-mono
      nerd-fonts.jetbrains-mono
      nerd-fonts.symbols-only
      wqy_zenhei
    ];

    fontconfig = {
      enable = true;
      # CJK first, so Chinese text never turns into tofu boxes
      defaultFonts = {
        # Serif is the one exception: Maple Mono has no serif face, and documents read
        # better in Noto Serif CJK anyway.
        serif = [
          "Noto Serif CJK SC"
          "Noto Serif"
        ];
        sansSerif = [
          "Maple Mono NF CN"
          "Noto Sans CJK SC"
          "Noto Sans"
        ];
        monospace = [
          "Maple Mono NF CN"
          "Noto Sans Mono CJK SC"
          "monospace"
        ];
        emoji = [ "Noto Color Emoji" ];
      };
      localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <alias binding="same"><family>sans-serif</family><prefer><family>Maple Mono NF CN</family></prefer></alias>
          <alias binding="same"><family>serif</family><prefer><family>Noto Serif CJK SC</family></prefer></alias>
          <alias binding="same"><family>monospace</family><prefer><family>Maple Mono NF CN</family></prefer></alias>
        </fontconfig>
      '';
    };
  };
}
