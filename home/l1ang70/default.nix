# User layer: dotfiles / user packages / the Hyprland configuration itself all live here
{
  inputs,
  pkgs,
  ...
}:
{
  imports = [
    ./hypr
    ./waybar.nix
  ];

  home = {
    username = "l1ang70";
    homeDirectory = "/home/l1ang70";
    stateVersion = "26.05";

    sessionVariables = {
      EDITOR = "nvim";
      VISUAL = "nvim";
      BROWSER = "chromium";
      TERMINAL = "ghostty";
    };

    sessionPath = [
      "$HOME/bin"
      "$HOME/.local/bin"
    ];

    packages = with pkgs; [
      # terminal / launcher
      wofi
      # browser
      chromium
      # media / documents
      vlc
      imv
      zathura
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
      wlogout
      # shell
      fish
    ];
  };

  # `docker compose` (the v2 plugin form): the docker-compose package only puts the
  # `docker-compose` binary on PATH, so expose it where the CLI looks for user plugins
  home.file.".docker/cli-plugins/docker-compose".source =
    "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";

  # Rime (fcitx5) user data. This is what opts into 雾凇拼音: nixpkgs ships rime-ice as
  # rime_ice_suggestion.yaml in the shared data dir (the upstream default.yaml is renamed
  # so it cannot clobber rime-data), and the patch below pulls it in. RIME writes its
  # compiled dictionaries and userdb next to this file, which is why the directory is not
  # symlinked wholesale.
  xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
    patch:
      __include: rime_ice_suggestion:/
  '';

  # Neovim: the LazyVim configuration lives in its own repo (flake input neovim-config) and
  # is linked in read-only. lazy.nvim still installs plugins at runtime into
  # ~/.local/share/nvim, which stays writable; only `:Lazy update` cannot rewrite the
  # committed lazy-lock.json.
  xdg.configFile."nvim".source = inputs.neovim-config;

  # GTK apps inherit the same typeface as the terminal (also what wofi picks up, since it
  # has no stylesheet)
  gtk = {
    enable = true;
    font = {
      name = "Maple Mono NF CN";
      size = 12;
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

        # Go
        set -gx GOPATH $HOME/Tools/go
        set -gx GOPROXY https://goproxy.cn,https://goproxy.io,direct

        # PATH
        fish_add_path -g $HOME/bin $GOPATH/bin $HOME/.local/bin

        # Rust (cargo)
        if test -d $HOME/.cargo/bin
            fish_add_path -g $HOME/.cargo/bin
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
        font-size = 14;
        theme = "Catppuccin Mocha";
        # Pure translucency, no blur: no compositor effect, so it costs almost nothing
        background-opacity = "0.92";
        shell-integration = "fish";
      };
    };

    # Prompt: config comes from starship.toml next to this file (ported from macOS)
    starship = {
      enable = true;
      settings = builtins.fromTOML (builtins.readFile ./starship.toml);
    };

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

    bat.enable = true;
    eza.enable = true;
    htop.enable = true;
  };

  # ---------- misc ----------
  services = {
    # mako notifications (used by Hyprland)
    mako = {
      enable = true;
      settings = {
        # `defaultTimeout` was renamed to this; the old name only warns now
        default-timeout = 8000;
        anchor = "top-right";
        margin = "8";
        width = "360";
      };
    };

    # Clipboard history
    cliphist.enable = true;
  };
}
