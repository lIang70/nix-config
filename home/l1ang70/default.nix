# User layer: dotfiles / user packages / the Hyprland configuration itself all live here
{
  lib,
  inputs,
  pkgs,
  ...
}:
let
  # Luciole comes from its own flake (upstream maintains the nix package), so it is
  # consumed as a flake input instead of being repackaged here.
  luciole = inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default;

  # cc-switch 4.0.47 from the local source package; 26.11 still ships 3.16.5.
  ccSwitch = pkgs.callPackage ../../pkgs/cc-switch { };

  # ArtCraft office apps that 26.11 does not backport, taken from the nixpkgs-unstable
  # input (see flake.nix) rather than repackaged here. photocraft and filmcraft stay on
  # nixpkgs: nixpkgs already carries the newest version it has for both, and bumping them
  # by hand means a full rustPlatform rebuild with a fresh cargoHash, not a cache hit.
  craftPkgs = inputs."nixpkgs-unstable".legacyPackages.${pkgs.stdenv.hostPlatform.system};

in
{
  imports = [
    ./hypr
  ];

  home = {
    username = "l1ang70";
    homeDirectory = "/home/l1ang70";
    stateVersion = "26.05";

    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      BROWSER = "google-chrome";
      TERMINAL = "ghostty";
    };

    sessionPath = [
      "$HOME/bin"
      "$HOME/.local/bin"
    ];

    packages = with pkgs; [
      # desktop shell: bar, launcher, notifications, wallpaper, clipboard, session menu,
      # lock screen. Replaces waybar / anyrun / mako / wofi / wlogout / hyprpaper / hyprlock.
      noctalia
      # native Wayland file manager (GUI), same project family as noctalia
      luciole
      # browser: Google Chrome (unfree, allowed in modules/core/nix.nix). Wayland comes from
      # NIXOS_OZONE_WL=1 plus the ELECTRON_OZONE_PLATFORM_HINT set in modules/desktop/hyprland.nix.
      google-chrome
      # mail
      thunderbird
      # messaging: Slack/Discord/WhatsApp/Telegram/... in one window. It is the repacked
      # .deb (mkFranzDerivation), not an Electron built from source, so there is no
      # per-nixpkgs override to write. Wayland needs nothing extra here: the wrapper
      # turns NIXOS_OZONE_WL=1 (modules/desktop/hyprland.nix) into
      # --ozone-platform-hint=auto --enable-features=WaylandWindowDecorations,...
      # Its accounts/settings live in ~/.config/Ferdium, which stays writable.
      ferdium
      # Tencent WeChat, official Linux build (unfree; allowUnfree is set in
      # modules/core/nix.nix). The package wrapper already wires up Wayland and
      # fcitx5, so no extra module is needed.
      wechat
      # media / documents
      vlc
      imv
      zathura
      # ArtCraft office apps. 26.11 froze them at 0.18.1/0.19.1/0.18.1, so they come from
      # the unstable pin; each package also ships its *-cli binary.
      craftPkgs.wordcraft # 0.19.1
      craftPkgs.gridcraft # 0.20.0
      craftPkgs.deckcraft # 0.20.0
      # ArtCraft media apps. nixpkgs is already at the newest version it has for both
      # (0.23.1 / 0.20.1), so they stay on the 26.11 pin; upstream is ahead (0.24.6 /
      # 0.21.1) but nowhere packaged yet.
      photocraft
      filmcraft
      # media toolbox
      aria2
      yt-dlp
      ffmpeg
      imagemagick
      ghostscript
      # OCR. Plain tesseract ships only the English traineddata, so add Chinese here
      (tesseract.override {
        enableLanguages = [
          "eng"
          "chi_sim"
        ];
      })
      # terminal / archive helpers
      chafa
      viu
      tree
      _7zz # 7-Zip (nixpkgs has no `sevenzip` attr)
      # utilities
      # starship / bat / eza / zoxide are not listed here on purpose: their
      # programs.*.enable options below already install them
      fastfetch
      btop
      lazygit
      tealdeer
      # GUI provider switcher (replaces the old CLI). It owns ~/.cc-switch and
      # creates a fresh SQLite database on first launch.
      ccSwitch
      # shell
      fish
    ];
  };

  # `docker compose` (the v2 plugin form): the docker-compose package only puts the
  # `docker-compose` binary on PATH, so expose it where the CLI looks for user plugins
  home.file.".docker/cli-plugins/docker-compose".source =
    "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";

  # Neovim: the LazyVim configuration lives in its own repo and is cloned into
  # ~/.config/nvim at activation time instead of being symlinked from the nix store.
  #
  # Why not a store symlink: lazy.nvim and LazyVim write into the config directory at
  # runtime (lazy-lock.json on every plugin install/update, lazyvim.json on `:LazyExtras`,
  # plus any local plugin edits). A store path is read-only, so every install died with
  #
  #   lock.lua:14: /home/<user>/.config/nvim/lazy-lock.json: Read-only file system
  #
  # A real checkout is writable, which also means `:Lazy update` can be committed and
  # pushed straight from ~/.config/nvim - no copy-back into this repo needed.
  #
  # The clone only happens when the directory is missing, so steady-state activations
  # stay offline and never touch local commits. The cost of dropping the flake input is
  # that flake.lock no longer pins the config: update it with `git -C ~/.config/nvim pull`.
  home.activation.nvimConfigClone = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    nvimDir="$HOME/.config/nvim"

    # Previous layout: the whole directory was a read-only store symlink. It is cleaned up
    # by linkGeneration, but never leave a stale link behind a hand-written directory.
    if [ -L "$nvimDir" ] && readlink "$nvimDir" | grep -q '^/nix/store/'; then
      run rm -f "$nvimDir"
    fi

    if [ ! -e "$nvimDir" ]; then
      _i 'Cloning neovim-config into %s' "$nvimDir"
      if ! run ${pkgs.git}/bin/git clone --quiet https://github.com/lIang70/neovim-config "$nvimDir"; then
        errorEcho "Cloning neovim-config failed; clone it manually into $nvimDir and re-run activation."
        exit 1
      fi
    fi
  '';

  # WowType and fcitx5 write runtime settings under ~/.config/fcitx5 and user data under
  # ~/.local/share/wowtype. Those must stay normal, user-writable directories - do not manage
  # files there with xdg.configFile/xdg.dataFile. The fcitx5 profile lives in
  # /etc/xdg/fcitx5/profile (modules/core/locale.nix) as a system default instead.
  #
  # Also drop Rime's leftover config/dictionary: it was replaced by WowType and its old
  # userdb/custom phrases are intentionally not migrated.
  home.activation.wowtypeWritableDirs = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    fcitxDir="$HOME/.config/fcitx5"

    # Previous layout: ~/.config/fcitx5/profile was a read-only Home Manager store symlink.
    # Remove it so fcitx5/WowType can create a writable user profile if they ever need to.
    if [ -L "$fcitxDir/profile" ]; then
      run rm -f "$fcitxDir/profile"
    fi

    if [ -d "$HOME/.local/share/fcitx5/rime" ]; then
      run rm -rf "$HOME/.local/share/fcitx5/rime"
    fi

    run mkdir -p "$fcitxDir/conf" "$HOME/.config/wowtype" "$HOME/.local/share/wowtype"
    run chmod u+rwx "$fcitxDir" "$fcitxDir/conf" "$HOME/.config/wowtype" "$HOME/.local/share/wowtype"
  '';

  # Noctalia templates rewrite these files whenever the palette changes, so they must be
  # ordinary writable user files rather than Home Manager store symlinks. Seed the base
  # contents from the repo on first use; use install instead of link so later local edits
  # (and the palette blocks Noctalia adds) survive a rebuild.
  home.activation.noctaliaWritableConfigs = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    starshipCfg="$HOME/.config/starship.toml"
    if [ -L "$starshipCfg" ] && readlink "$starshipCfg" | grep -q '^/nix/store/'; then
      run rm -f "$starshipCfg"
    fi
    if [ ! -e "$starshipCfg" ]; then
      run install -D -m 644 ${./starship.toml} "$starshipCfg"
    fi

    if [ ! -e "$HOME/.config/fastfetch/config.jsonc" ]; then
      run install -D -m 644 ${./fastfetch.jsonc} "$HOME/.config/fastfetch/config.jsonc"
    fi

    batCfg="$HOME/.config/bat/config"
    if [ -L "$batCfg" ] && readlink "$batCfg" | grep -q '^/nix/store/'; then
      run rm -f "$batCfg"
    fi
    if [ ! -e "$batCfg" ]; then
      run install -D -m 644 ${./bat-config} "$batCfg"
    fi

    # Noctalia's lazygit template owns gui.theme; keep the file writable and free
    # of darkTheme/lightTheme overrides so the palette's selected-line highlight applies.
    if [ ! -e "$HOME/.config/lazygit/config.yml" ]; then
      run install -D -m 644 ${./lazygit-config.yml} "$HOME/.config/lazygit/config.yml"
    fi
  '';

  # xdg.dataFile stays in its own attribute set (statix flags repeated top-level keys).
  # Local user data written by addons is not managed here.
  xdg = {
    dataFile = {
      # Rounded, shadowed variants of WowType's fcitx5 Classic UI theme. Upstream's
      # classicui theme is intentionally square and opaque (only its GNOME Shell panel
      # gets rounded corners); these add an RGBA 9-slice panel for Hyprland/Wayland.
      "fcitx5/themes/wowtype-rounded".source = ./fcitx5/themes/wowtype-rounded;
      "fcitx5/themes/wowtype-rounded-dark".source = ./fcitx5/themes/wowtype-rounded-dark;

      # Local Noctalia plugin: DeepSeek balance, Volcengine Ark quota, Bailian
      # Token Plan quota, and Kimi Code usage. The DeepSeek key is a secret
      # setting stored in Noctalia's settings, so no secret is copied into the
      # store. Edits require a Home Manager switch; to iterate without one, the
      # plugin README suggests
      # `ln -sfn "$PWD" ~/.local/share/noctalia/plugins/ai-usage`, and `force`
      # lets activation put the store copy back instead of failing the whole
      # switch with "Existing file ... would be clobbered".
      "noctalia/plugins/ai-usage" = {
        source = ./noctalia/plugins/ai-usage;
        force = true;
      };
    };
  };

  # GTK/Qt look: Catppuccin Mocha (matching the Noctalia bar and the Hyprland border),
  # Papirus icons and Bibata cursors. The theme package is overridden from nixpkgs'
  # default frappe/blue to mocha/blue so the name below resolves.
  home.pointerCursor = {
    enable = true;
    package = pkgs.bibata-cursors;
    name = "Bibata-Modern-Classic";
    size = 24;
    gtk.enable = true;
    x11 = {
      enable = true;
      defaultCursor = true;
    };
  };

  gtk = {
    enable = true;
    font = {
      name = "Maple Mono NF CN";
      size = 11;
    };
    theme = {
      name = "catppuccin-mocha-blue-standard";
      package = pkgs.catppuccin-gtk.override {
        variant = "mocha";
        accents = [ "blue" ];
        size = "standard";
      };
    };
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  # Every programs.* lives in this one attribute set: statix flags a repeated top-level key,
  # and the section comments below keep it readable
  programs = {
    home-manager.enable = true;

    # ---------- shell ----------
    # Fish, with the interactive setup ported from the macOS dotfiles: the parts that were
    # Homebrew/Docker/OrbStack specific are gone, the rest is behaviour-identical.
    fish = {
      enable = true;

      shellAliases = {
        ll = "eza -alh --group-directories-first";
        lt = "eza --tree --level=2";
        rebuild = "sudo nixos-rebuild switch --flake ~/nix-config#maco";
        update = "nix flake update --flake ~/nix-config && sudo nixos-rebuild switch --flake ~/nix-config#maco";
        gc = "sudo nix-collect-garbage --delete-older-than 14d";
      };

      # Wrapped in `status is-interactive` by home-manager.
      # starship / zoxide / fzf / direnv hooks are injected by their own programs.* modules,
      # so they are deliberately not sourced here.
      interactiveShellInit = ''
        # No greeting
        set -g fish_greeting

        # Go: module cache and `go install` binaries live under ~/Devops, so they are easy to
        # back up and easy to wipe independently of the home directory
        set -gx GOPATH $HOME/Devops/go
        set -gx GOPROXY https://goproxy.cn,https://goproxy.io,direct

        # Rust: cargo's registry cache and `cargo install` binaries under ~/Devops as well.
        # rustc/cargo come from nixpkgs (no rustup), so RUSTUP_HOME only matters if rustup is
        # ever added; keeping it here means one place holds all Rust state.
        set -gx CARGO_HOME $HOME/Devops/rust/cargo
        set -gx RUSTUP_HOME $HOME/Devops/rust/rustup

        # PATH
        fish_add_path -g $HOME/bin $GOPATH/bin $HOME/.local/bin

        # cargo's bin dir only exists after the first `cargo install`
        if test -d $CARGO_HOME/bin
            fish_add_path -g $CARGO_HOME/bin
        end

        # pyenv / fnm: only wired up when they happen to be installed
        if type -q pyenv
            set -gx PYENV_ROOT $HOME/.pyenv
            test -d $PYENV_ROOT/bin; and fish_add_path -g $PYENV_ROOT/bin
            pyenv init - | source
            pyenv virtualenv-init - | source
        end

        if type -q fnm
            fnm env --use-on-cd | source
        end

        # fzf colours generated from Noctalia's palette (fzf template).
        if test -f "$HOME/.config/fzf/themes/noctalia.fish"
            source "$HOME/.config/fzf/themes/noctalia.fish"
        end
      '';
    };

    # ---------- terminal ----------
    # Ghostty, ported from the macOS config
    # (~/Library/Application Support/com.mitchellh.ghostty/config): same font, size,
    # theme and translucency. shell-integration is fish here, not zsh.
    ghostty = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        font-family = "Maple Mono NF CN";
        font-size = 10;
        theme = "Catppuccin Mocha";
        # Pane splits. Kept off ctrl+d, which the shell itself uses (EOF in bash/zsh,
        # delete-char in fish). Ghostty's built-in ctrl+shift+o / ctrl+shift+e stay active
        # too: `keybind` appends, it does not replace; `clearDefaultKeybinds` would drop
        # every default.
        keybind = [
          "ctrl+alt+d=new_split:right"
          "ctrl+alt+shift+d=new_split:down"
        ];
        # Pure translucency, no blur: no compositor effect, so it costs almost nothing
        background-opacity = "0.92";
        shell-integration = "fish";
        # Slightly slimmer GTK tab bar (~47px -> ~39px). There is no config key for
        # the height: libadwaita's AdwTabBar hardcodes it, so the stylesheet next to
        # this file overrides its padding. Delete this line to go back to the default.
        gtk-custom-css = "${./ghostty-tab-bar.css}";
      };
    };

    # Prompt: starship.toml next to this file is the base config. It is seeded into a
    # writable ~/.config/starship.toml by activation so Noctalia's starship template can
    # inject the active-palette block (see noctaliaWritableConfigs above).
    starship.enable = true;

    # ---------- git ----------
    git = {
      enable = true;
      settings = {
        user.name = "l1ang70";
        user.email = "gog_017@outlook.com";
        init.defaultBranch = "main";
        pull.rebase = true;
        push.autoSetupRemote = true;
        core.editor = "nvim";
        diff.colorMoved = "zebra";

        # gh keeps the GitHub token in the keyring; this is the helper `gh auth setup-git`
        # would normally add. It cannot do that here because home-manager renders
        # ~/.config/git/config read-only, so wire it up declaratively instead.
        credential."https://github.com".helper = "!${pkgs.gh}/bin/gh auth git-credential";
      };
    };

    # ---------- other CLI ----------
    # The system-level direnv switch lives in modules/profiles/dev.nix; the fish hook and
    # nix-direnv wiring have to be done per user, so they are enabled again here
    direnv = {
      enable = true;
      nix-direnv.enable = true;
    };

    fzf = {
      enable = true;
      enableFishIntegration = true;
    };

    zoxide = {
      enable = true;
      enableFishIntegration = true;
    };

    bat = {
      enable = true;
      # Ghostty registers its bat syntax through programs.bat.config, which would make
      # Home Manager manage ~/.config/bat/config as a read-only store symlink. Noctalia's
      # bat template rewrites that file with the active theme, so keep it as the writable
      # file seeded by noctaliaWritableConfigs; the Ghostty syntax package is still linked.
      config = lib.mkForce { };
    };
    eza.enable = true;
  };

  # Noctalia: the desktop shell (bar, launcher, notifications, wallpaper, clipboard,
  # session menu, lock screen). It replaced waybar/anyrun/mako/wofi/wlogout/hyprpaper.
  # The active Catppuccin Mocha palette drives the shell, app templates and the custom
  # rounded fcitx5 theme; Ghostty, GTK and the Hyprland borders are pinned to match.
  xdg.configFile = {
    "noctalia/config.toml".text = ''
      [shell]
      time_format = "{:%H:%M}"
      date_format = "%a %d %b"

      [shell.screen_corners]
      enabled = true
      size = 32

      # Push wallpaper, palette, font and monitor layout to Noctalia Greeter whenever they
      # change. modules/desktop/greeter.nix allows this user to run the sync helper without
      # a password prompt.
      [shell.greeter_sync]
      auto_sync = true

      [theme]
      mode = "dark"
      source = "builtin"
      builtin = "Catppuccin"

      [theme.templates]
      enable_builtin_templates = true
      builtin_ids = [ "luciole", "btop" ]
      enable_community_templates = true
      community_ids = [ "lazyvim", "fastfetch", "lazygit", "starship", "bat", "eza", "fzf", "obs" ]

      # Keep the rounded, shadowed Classic UI candidate window and drive its colours from
      # the active palette with user templates instead of the square community fcitx5 theme.
      [theme.templates.user.fcitx5-rounded-panel]
      input_path = "${./noctalia-templates/fcitx5/panel.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/panel.svg"
      index = 1

      [theme.templates.user.fcitx5-rounded-highlight]
      input_path = "${./noctalia-templates/fcitx5/highlight.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/highlight.svg"
      index = 2

      [theme.templates.user.fcitx5-rounded-prev]
      input_path = "${./noctalia-templates/fcitx5/prev.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/prev.svg"
      index = 3

      [theme.templates.user.fcitx5-rounded-next]
      input_path = "${./noctalia-templates/fcitx5/next.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/next.svg"
      index = 4

      [theme.templates.user.fcitx5-rounded-arrow]
      input_path = "${./noctalia-templates/fcitx5/arrow.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/arrow.svg"
      index = 5

      [theme.templates.user.fcitx5-rounded-radio]
      input_path = "${./noctalia-templates/fcitx5/radio.svg}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/radio.svg"
      index = 6

      [theme.templates.user.fcitx5-rounded-theme]
      input_path = "${./noctalia-templates/fcitx5/theme.conf}"
      output_path = "$XDG_DATA_HOME/fcitx5/themes/noctalia-rounded/theme.conf"
      post_hook = "bash ${./noctalia-templates/fcitx5/apply.sh}"
      index = 10
      hook_async = false

      [wallpaper]
      enabled = true
      fill_mode = "crop"

      [wallpaper.default]
      path = "/etc/wallpaper"

      [notification]
      enable_daemon = true
      show_app_name = true
      show_actions = true
      # default is 360 px, which truncates diagnostic messages; 480 is near the maximum
      width = 480
      keep_dismissed_in_history = true
      history_retention_hours = 72

      [lockscreen]
      fingerprint = false
      # Soft Catppuccin surface wash over the blurred wallpaper, matching the greeter.
      blur_intensity = 0.45
      tint_intensity = 0.35
      tint_color = "surface"
      # A calm single fade instead of the default pool of twelve random transitions.
      transition = [ "fade" ]
      transition_duration = 800.0
      edge_smoothness = 0.5

      # Lockscreen widgets mirror the Glyph desktop dashboard: dot-matrix clock, date and
      # greeting on the left, calendar card on the right, and a rounded glass login box
      # below. Positions assume the single 1920x1080 HDMI-A-1 output.
      [lockscreen_widgets]
      enabled = true
      schema_version = 2
      widget_order = [ "lock_clock", "lock_date", "lock_greeting", "lock_calendar", "lockscreen-login-box@HDMI-A-1" ]

      [lockscreen_widgets.grid]
      visible = true
      cell_size = 16
      major_interval = 4

      [lockscreen_widgets.widget.lock_clock]
      type = "clock"
      output = "HDMI-A-1"
      cx = 360.0
      cy = 230.0
      box_width = 640.0
      box_height = 170.0
      rotation = 0.0

      [lockscreen_widgets.widget.lock_clock.settings]
      clock_style = "digital"
      format = "{:%H:%M}"
      font_family = "Doto"
      color = "on_surface"
      shadow = true
      center_text = true
      background = false

      [lockscreen_widgets.widget.lock_date]
      type = "clock"
      output = "HDMI-A-1"
      cx = 360.0
      cy = 340.0
      box_width = 620.0
      box_height = 30.0
      rotation = 0.0

      [lockscreen_widgets.widget.lock_date.settings]
      clock_style = "digital"
      format = "{:%A · %d %B}"
      font_family = "Space Mono"
      color = "on_surface_variant"
      shadow = true
      center_text = true
      background = false

      [lockscreen_widgets.widget.lock_greeting]
      type = "label"
      output = "HDMI-A-1"
      cx = 360.0
      cy = 470.0
      box_width = 620.0
      box_height = 120.0
      rotation = 0.0

      [lockscreen_widgets.widget.lock_greeting.settings]
      title = "Welcome back,"
      description = "l1ang70."
      font_family = "Space Grotesk"
      color = "on_surface"
      opacity = 1.0
      shadow = true
      background = false

      [lockscreen_widgets.widget.lock_calendar]
      type = "calendar"
      output = "HDMI-A-1"
      cx = 1620.0
      cy = 230.0
      box_width = 430.0
      box_height = 270.0
      rotation = 0.0

      [lockscreen_widgets.widget.lock_calendar.settings]
      font_family = "Space Mono"
      show_events = true
      show_week_numbers = false
      show_events_location = false
      background = true
      background_color = "surface_container"
      background_opacity = 0.86
      background_radius = 24.0
      background_padding = 18.0

      [lockscreen_widgets.widget."lockscreen-login-box@HDMI-A-1"]
      type = "login_box"
      output = "HDMI-A-1"
      cx = 960.0
      cy = 898.0
      box_width = 810.0
      box_height = 196.0
      rotation = 0.0

      [lockscreen_widgets.widget."lockscreen-login-box@HDMI-A-1".settings]
      layout = "regular"
      background_color = "surface_container"
      background_opacity = 0.72
      background_radius = 24.0
      input_opacity = 0.9
      input_radius = 12.0
      center_password_text = false
      show_session_buttons = true
      show_media = true
      show_media_controls = true
      show_weather = true
      show_login_button = true
      show_password_reveal = true
      show_unlock_hint = true
      show_caps_lock = true
      show_keyboard_layout = true

      [bar.main]
      position = "top"
      thickness = 34
      background_opacity = 0.0
      compositor_blur = true
      shadow = true
      radius = 12
      margin_ends = 180
      margin_edge = 8
      padding = 12
      widget_spacing = 6
      capsule = true
      start = [ "launcher", "wallpaper", "workspaces" ]
      center = [ "clock" ]
      end = [ "media", "tray", "notifications", "clipboard", "network", "bluetooth", "volume", "brightness", "control-center", "session" ]

      # Glyph-inspired desktop dashboard: dot-matrix clock, date, greeting and calendar.
      # Positions assume a 1920x1080 output.
      [desktop_widgets]
      enabled = true
      schema_version = 2
      widget_order = [ "glyph_clock", "glyph_date", "glyph_greeting", "glyph_calendar" ]

      [desktop_widgets.grid]
      visible = true
      cell_size = 16
      major_interval = 4

      [desktop_widgets.widget.glyph_clock]
      type = "clock"
      cx = 360.0
      cy = 230.0
      box_width = 640.0
      box_height = 170.0
      rotation = 0.0

      [desktop_widgets.widget.glyph_clock.settings]
      clock_style = "digital"
      format = "{:%H:%M}"
      font_family = "Doto"
      color = "on_surface"
      shadow = true
      center_text = true
      background = false

      [desktop_widgets.widget.glyph_date]
      type = "clock"
      cx = 360.0
      cy = 340.0
      box_width = 620.0
      box_height = 30.0
      rotation = 0.0

      [desktop_widgets.widget.glyph_date.settings]
      clock_style = "digital"
      format = "{:%A · %d %B}"
      font_family = "Space Mono"
      color = "on_surface_variant"
      shadow = true
      center_text = true
      background = false

      [desktop_widgets.widget.glyph_greeting]
      type = "label"
      cx = 360.0
      cy = 470.0
      box_width = 620.0
      box_height = 120.0
      rotation = 0.0

      [desktop_widgets.widget.glyph_greeting.settings]
      title = "Good afternoon,"
      description = "nothing."
      font_family = "Space Grotesk"
      color = "on_surface"
      opacity = 1.0
      shadow = true
      background = false

      [desktop_widgets.widget.glyph_calendar]
      type = "calendar"
      cx = 1620.0
      cy = 230.0
      box_width = 430.0
      box_height = 270.0
      rotation = 0.0

      [desktop_widgets.widget.glyph_calendar.settings]
      font_family = "Space Mono"
      show_events = true
      show_week_numbers = false
      show_events_location = false
      background = true
      background_color = "surface_container"
      background_opacity = 0.86
      background_radius = 24.0
      background_padding = 18.0

    '';
  };

  # Kept manual instead of using HM's programs.noctalia module: the unit is bound to
  # hyprland-session.target, so it starts after the compositor.
  systemd.user.services.noctalia = {
    Unit = {
      Description = "Noctalia Wayland desktop shell";
      Documentation = [ "https://docs.noctalia.dev/v5/" ];
      PartOf = [ "hyprland-session.target" ];
      After = [ "hyprland-session.target" ];
    };
    Service = {
      ExecStart = "${pkgs.noctalia}/bin/noctalia";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "hyprland-session.target" ];
  };

  # ---------- misc ----------
}
