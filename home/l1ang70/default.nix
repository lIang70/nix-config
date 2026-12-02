# User layer: dotfiles / user packages / the Hyprland configuration itself all live here
{
  inputs,
  pkgs,
  ...
}:
let
  # Packaged in this repo (pkgs/cc-switch): upstream only ships AppImages and there is no
  # nixpkgs entry. callPackage resolves its inputs from the same pkgs, so no overlay is
  # needed - which also keeps the CI test node working.
  ccSwitch = pkgs.callPackage ../../pkgs/cc-switch { };
in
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
      # provider switcher for Claude Code / Codex / Gemini CLI (AppImage wrapper)
      ccSwitch
      # shell
      fish
    ];
  };

  # `docker compose` (the v2 plugin form): the docker-compose package only puts the
  # `docker-compose` binary on PATH, so expose it where the CLI looks for user plugins
  home.file.".docker/cli-plugins/docker-compose".source =
    "${pkgs.docker-compose}/libexec/docker/cli-plugins/docker-compose";

  # Neovim: the LazyVim configuration lives in its own repo (flake input neovim-config) and
  # is linked in read-only. lazy.nvim still installs plugins at runtime into
  # ~/.local/share/nvim, which stays writable; only `:Lazy update` cannot rewrite the
  # committed lazy-lock.json.
  #
  # xdg.configFile / xdg.dataFile sit in one attribute set here, otherwise statix flags the
  # repeated top-level key.
  xdg = {
    configFile = {
      "nvim".source = inputs.neovim-config;

      # fcitx5's input method list. Without this the profile is empty, so `fcitx5-remote -t`
      # (the SUPER+SPACE bind and the waybar pill) toggles between nothing and nothing, which
      # is why it looked like "the keyboard does not respond". Rime has to be *in* the group
      # for it to be switchable at all. fcitx5 rewrites this file when you edit IMEs in
      # configtool, so change the list here instead - the file is a read-only store symlink
      # on purpose.
      "fcitx5/profile".text = ''
        [Groups/0]
        Name=Default
        Default Layout=us
        DefaultIM=rime

        [Groups/0/Items/0]
        Name=keyboard-us
        Layout=

        [Groups/0/Items/1]
        Name=rime
        Layout=

        [GroupOrder]
        0=Default
      '';
    };

    # Rime user data. This is what opts into 雾凇拼音: nixpkgs ships rime-ice as
    # rime_ice_suggestion.yaml in the shared data dir (the upstream default.yaml is renamed
    # so it cannot clobber rime-data), and the patch below pulls it in. RIME writes its
    # compiled dictionaries and userdb next to this file, which is why the directory is not
    # symlinked wholesale.
    dataFile."fcitx5/rime/default.custom.yaml".text = ''
      patch:
        __include: rime_ice_suggestion:/
    '';
  };

  # GTK/Qt look: Catppuccin Mocha (matching the waybar pills and the Hyprland border),
  # Papirus icons and Bibata cursors. The theme package is overridden from nixpkgs'
  # default frappe/blue to mocha/blue so the name below resolves.
  home.pointerCursor = {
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
      size = 12;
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

  # wofi is the launcher ($menu in hyprland.nix); style it to match the bar instead of
  # letting it fall back to its stock white theme
  programs.wofi = {
    enable = true;
    settings = {
      width = 480;
      height = 360;
      location = "center";
      prompt = "run: ";
      filter-rate = 1;
      insensitive = true;
      allow-images = true;
      term = "ghostty -e";
    };
    style = ''
      window {
        background-color: rgba(30, 30, 46, 0.95);
        border: 2px solid #89b4fa;
        border-radius: 14px;
        font-family: "Maple Mono NF CN", "Noto Sans CJK SC", sans-serif;
        font-size: 14px;
        color: #cdd6f4;
      }

      #input {
        margin: 10px;
        padding: 6px 10px;
        border: none;
        border-radius: 10px;
        background-color: #313244;
        color: #cdd6f4;
      }

      #inner-box {
        margin: 0 10px 10px 10px;
      }

      #entry {
        padding: 6px 10px;
        border-radius: 10px;
      }

      #entry:selected {
        background-color: #89b4fa;
        color: #1e1e2e;
      }

      #text:selected {
        color: #1e1e2e;
      }
    '';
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

    # yazi: TUI file manager, launched with SUPER+E in Ghostty. nixpkgs wraps it with the
    # optional deps it wants for previews (ffmpeg-headless, poppler-utils, chafa, fd,
    # ripgrep, fzf, zoxide, jq, _7zz, imagemagick), so nothing extra has to be listed.
    # enableFishIntegration provides the `y` wrapper that cd's to the last visited folder.
    yazi = {
      enable = true;
      enableFishIntegration = true;
    };

    # anyrun: the Spotlight-like launcher (SUPER+D). nixpkgs' anyrun already ships the
    # plugins as .so files in its own store path, so they are referenced directly instead of
    # packaging them separately:
    #   applications  .desktop entries
    #   rink          calculator + unit conversion ("2+2", "10km in miles")
    #   symbols       unicode picker
    #   kidex         file search (indexes $HOME in the background - drop the line if the
    #                 indexing ever gets in the way)
    #   stdin         pipe anything in, e.g. `cliphist list | anyrun --plugins ...`
    #   websearch     hands the query to $BROWSER (chromium)
    anyrun = {
      enable = true;
      config = {
        plugins = [
          "${pkgs.anyrun}/lib/libapplications.so"
          "${pkgs.anyrun}/lib/librink.so"
          "${pkgs.anyrun}/lib/libsymbols.so"
          "${pkgs.anyrun}/lib/libkidex.so"
          "${pkgs.anyrun}/lib/libstdin.so"
          "${pkgs.anyrun}/lib/libwebsearch.so"
        ];
        width.absolute = 720;
        x.fraction = 0.5;
        y.fraction = 0.22;
        hideIcons = false;
        maxEntries = 12;
      };

      # Same visual language as the bar and the lock screen: rounded, translucent,
      # Catppuccin Mocha, blue accent for the selected row.
      extraCss = ''
        window {
          background: rgba(24, 24, 37, 0.96);
          border: 2px solid #89b4fa;
          border-radius: 14px;
          padding: 6px;
        }

        #entry {
          background: #313244;
          color: #cdd6f4;
          border-radius: 10px;
          padding: 8px 12px;
          margin: 4px 4px 8px 4px;
          caret-color: #89b4fa;
        }

        #list {
          background: transparent;
        }

        #list > row {
          border-radius: 10px;
          padding: 4px 8px;
        }

        #list > row:hover {
          background: #313244;
        }

        #list > row:selected {
          background: #89b4fa;
          color: #1e1e2e;
        }

        #list > row:selected label {
          color: #1e1e2e;
        }
      '';
    };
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
        margin = "10";
        width = "360";
        padding = "12";
        # Catppuccin Mocha, same pill radius as the waybar modules
        background-color = "#1e1e2eF2";
        text-color = "#cdd6f4";
        border-color = "#89b4fa";
        border-size = "2";
        border-radius = "12";
        font = "Maple Mono NF CN 11";
        progress-color = "over #89b4fa";
      };
    };

    # Clipboard history
    cliphist.enable = true;
  };
}
