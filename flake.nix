{
  description = "l1ang70's NixOS configuration - AOOSTAR MACO (R7 PRO 8845HS) + Hyprland";

  inputs = {
    # Switch this line to github:NixOS/nixpkgs/nixos-unstable to track unstable
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    # Only for packages that 26.05 does not carry yet (currently cc-switch 3.16.5).
    # Deliberately not following `nixpkgs`: following would evaluate it against 26.05,
    # where the attribute does not exist.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    # Generic hardware modules per machine/platform (CPU power management, GPUs, ...)
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      # follows is mandatory here, otherwise there are two nixpkgs and HM drifts away
      # from the system version
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # My Neovim setup (LazyVim, plain Lua). It is not a flake - just a config repo - so it
    # is pulled in as a plain source tree and symlinked to ~/.config/nvim
    neovim-config = {
      url = "github:lIang70/neovim-config";
      flake = false;
    };

    # Luciole, the native Wayland file manager from the Noctalia project. Upstream ships
    # and maintains its own nix package (targeting nixpkgs-unstable), so it is consumed as a
    # flake input instead of being repackaged here.
    luciole.url = "github:noctalia-dev/luciole";

    # Pi coding agent. nixpkgs (even nixos-unstable) lags upstream releases: 26.05 ships
    # 0.75.4 while upstream is already on 1.x. Upstream maintains its own Nix package, so
    # follow its `stable` branch (latest release, currently v1.8.0) and build it against
    # this repo's nixpkgs instead of pulling a second copy.
    pi = {
      url = "github:earendil-works/pi/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Noctalia desktop shell. nixos-26.05 pins 5.0.1 while upstream is on 5.6.0; upstream
    # maintains its own Nix package, so pin the release tag and build it against this
    # repo's nixpkgs. Bump the tag when upgrading.
    noctalia = {
      url = "github:noctalia-dev/noctalia/v5.6.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      nixpkgs,
      home-manager,
      ...
    }@inputs:
    let
      # Machine facts as plain data. Modules branch on these with lib.mkIf / lib.optional
      # (never on probed hardware - that would break evaluation in CI and on remote
      # builders). Add one attrset per machine when a second host appears.
      hostFacts = {
        name = "maco";
        laptop = false;
        cpu = "amd";
        gpu = "amd";
      };

      # The VM smoke test is not a machine: it reuses the same modules as maco but skips
      # the AMD hardware layer and Steam, so it boots in CI in a couple of minutes.
      vmFacts = {
        name = "vm";
        laptop = false;
        cpu = "amd";
        gpu = "amd";
      };

      pkgs = nixpkgs.legacyPackages.x86_64-linux;
    in
    {
      nixosConfigurations.maco = nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = { inherit inputs hostFacts; };
        modules = [
          # Host layer: assembly list + this machine's hardware capabilities
          ./hosts/maco

          # Bring home-manager into the system layer
          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "bak";
              extraSpecialArgs = { inherit inputs hostFacts; };
            };
          }
        ];
      };

      # The desktop as a virtual machine, for looking at it without touching maco.
      # aarch64 because that is what Apple Silicon hosts can virtualise at native speed.
      nixosConfigurations.vm = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = {
          inherit inputs;
          hostFacts = vmFacts;
        };
        modules = [
          ./hosts/vm

          home-manager.nixosModules.home-manager
          {
            home-manager = {
              useGlobalPkgs = true;
              useUserPackages = true;
              backupFileExtension = "bak";
              extraSpecialArgs = {
                inherit inputs;
                hostFacts = vmFacts;
              };
            };
          }
        ];
      };

      formatter.x86_64-linux = pkgs.nixfmt-rfc-style;

      # `nix flake check` (and therefore CI) evaluates this; `nix build
      # .#checks.x86_64-linux.smoke` boots it. It asserts the things evaluation cannot:
      # that fontconfig really resolves to Maple Mono, that home-manager's generated
      # Ghostty/Hyprland config is accepted by the real binaries, that the proxy service
      # comes up, and that the CLI tools in the dev profile run.
      checks.x86_64-linux.smoke = pkgs.testers.runNixOSTest {
        name = "smoke";

        # The desktop pulls in google-chrome (unfree). The test framework makes the nodes'
        # `nixpkgs.*` options read-only by default, so allow them to be configured here -
        # that is what lets the node set allowUnfree below.
        node.pkgsReadOnly = false;

        nodes.machine = { lib, ... }: {
          # google-chrome is unfree
          nixpkgs.config.allowUnfree = true;

          imports = [
            # No hardware stub here on purpose: nixosTest pins `nixpkgs.pkgs` (and with it
            # hostPlatform) inside its own read-only module, so importing
            # .github/ci/hardware-configuration.nix would collide on nixpkgs.hostPlatform.
            # The test framework creates the disk image and root filesystem itself.

            # System layer, minus the AMD-only hardware modules and Steam.
            # modules/core/nix.nix is deliberately left out: nixosTest instantiates the VM
            # with a pinned `nixpkgs.pkgs`, which makes `nixpkgs.config` a `types.unique`
            # option, so any module defining allowUnfree would abort evaluation. That module
            # only carries nix daemon settings and the unfree switch, neither of which is
            # exercised by this test.
            ./modules/core/locale.nix
            ./modules/core/users.nix
            ./modules/desktop/hyprland.nix
            ./modules/desktop/audio.nix
            ./modules/desktop/fonts.nix
            ./modules/desktop/proxy.nix
            ./modules/desktop/greeter.nix
            ./modules/desktop/wallpaper.nix

            # Feature layer: the CLI tools the test asserts on (gh, tectonic, kubectl,
            # pi) live here. Gaming/Steam is deliberately not enabled.
            ./modules/profiles/dev.nix

            # User layer
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "bak";
                extraSpecialArgs = {
                  inherit inputs;
                  hostFacts = vmFacts;
                };
                users.l1ang70 = import ./home/l1ang70;
              };
            }
          ];

          # modules/desktop/hyprland.nix branches on hostFacts; a VM is not a laptop
          _module.args.hostFacts = vmFacts;

          my.dev.enable = true;

          # cage needs a usable DRM/GPU device and the test VM has none, so the greeter would
          # restart-loop. Replace its command with something harmless instead of disabling the
          # unit: the assertions below want to inspect the real unit (its environment decides
          # whether ReGreet can find the Hyprland session at all).
          services.greetd.settings.default_session.command = lib.mkForce "sleep infinity";

          # profiles/dev.nix also enables the Docker daemon. Nested Docker only slows the
          # VM down (it restart-loops without a proper cgroup setup) and nothing here
          # asserts on it, so keep the CLI tools and drop the daemon.
          virtualisation.docker.enable = lib.mkForce false;

          # Test scaffolding: fc-match lives in fontconfig.bin, which a headless system
          # does not necessarily have on PATH
          environment.systemPackages = [ pkgs.fontconfig.bin ];
        };

        testScript = ''
          start_all()
          machine.wait_for_unit("multi-user.target")

          # fontconfig: the system-wide typeface really is Maple Mono NF CN
          for query in ["monospace", "sans-serif"]:
              match = machine.succeed(f"fc-match {query}").strip()
              assert "Maple Mono NF CN" in match, f"{query} resolves to {match!r}"

          # tesseract carries the Chinese traineddata (it is in the user package list)
          langs = machine.succeed("su - l1ang70 -c 'tesseract --list-langs 2>&1'")
          assert "chi_sim" in langs, langs

          # home-manager really deployed the configs. hyprland.conf, not hyprland.lua:
          # modules/desktop/hypr/hyprland.nix pins configType = "hyprlang", because
          # home-manager's Lua renderer emits `hl.$mod("SUPER")`, which is not valid Lua.
          machine.succeed("test -f /home/l1ang70/.config/ghostty/config")
          machine.succeed("test -f /home/l1ang70/.config/hypr/hyprland.conf")

          # Ghostty accepts the generated config, and the font it asks for is the one we
          # installed (a missing config file also exits 0, hence the assertions above)
          machine.succeed(
              "su - l1ang70 -c 'ghostty +validate-config "
              "--config-file=$HOME/.config/ghostty/config'"
          )
          ghostty_conf = machine.succeed("cat /home/l1ang70/.config/ghostty/config")
          assert "font-family = Maple Mono NF CN" in ghostty_conf, ghostty_conf

          # the Hyprland config points at Ghostty and matches its Wayland app id
          hypr = machine.succeed("cat /home/l1ang70/.config/hypr/hyprland.conf")
          assert "$terminal=ghostty" in hypr, hypr
          assert "match:class ^(com[.]mitchellh[.]ghostty)$, opacity 1.0 0.85" in hypr, hypr

          # Nothing that already has a systemd user unit may also be started from
          # exec-once (the classic "two bars" mistake). Derived from the units
          # home-manager actually deployed, so it keeps working as units are added.
          units = [
              u.rsplit("/", 1)[-1].removesuffix(".service")
              for u in machine.succeed("ls /home/l1ang70/.config/systemd/user/*.service").split()
          ]
          exec_lines = [l for l in hypr.splitlines() if l.startswith("exec-once")]
          for unit in units:
              for line in exec_lines:
                  assert f"exec-once = {unit} " not in line + " ", (
                      f"{unit} has a systemd unit and is also started from {line!r}"
                  )

          # Hyprland itself must accept the generated config. This is the check that
          # catches removed options (gestures.workspace_swipe), renamed effects
          # (suppressevent -> suppress_event) and dispatchers (togglesplit).
          machine.succeed(
              "su - l1ang70 -c 'mkdir -p /tmp/xdg"
              " && XDG_RUNTIME_DIR=/tmp/xdg hyprland --verify-config"
              " -c /home/l1ang70/.config/hypr/hyprland.conf'"
          )

          # ... and a control, so the assertion above can never silently become a no-op:
          # the pre-0.53 windowrule syntax must be rejected
          machine.succeed(
              "printf 'windowrule=float, class:^(kitty)$\\n' > /tmp/broken.conf"
          )
          machine.fail(
              "su - l1ang70 -c 'XDG_RUNTIME_DIR=/tmp/xdg hyprland --verify-config"
              " -c /tmp/broken.conf'"
          )

          # 雾凇拼音: the override must actually reach the system closure. Check the two
          # things that matter - the addon fcitx5 will load carries the rime-ice data, and
          # the data is part of /run/current-system at all.
          addon = machine.succeed(
              "ls -d /nix/store/*-fcitx5-rime-*/share/rime-data | head -1"
          ).strip()
          machine.succeed(f"test -f {addon}/rime_ice.schema.yaml")
          machine.succeed(f"test -f {addon}/rime_ice_suggestion.yaml")
          machine.succeed(f"test -d {addon}/cn_dicts")
          machine.succeed("nix-store -qR /run/current-system | grep -q -- -rime-ice-")
          rime_user = machine.succeed("cat /home/l1ang70/.local/share/fcitx5/rime/default.custom.yaml")
          assert "__include: rime_ice_suggestion:/" in rime_user, rime_user

          # fcitx5 only switches to an input method that is in its profile; with an empty
          # profile `fcitx5-remote -t` (SUPER+SPACE and the Noctalia bar pill) does nothing
          fcitx_profile = machine.succeed("cat /home/l1ang70/.config/fcitx5/profile")
          assert "DefaultIM=rime" in fcitx_profile, fcitx_profile
          assert "Name=rime" in fcitx_profile, fcitx_profile

          # Login and lock screen are meant to look like the same product: ReGreet on cage
          # (system-level, greeter user) and noctalia's lock screen share the wallpaper
          # at /etc/wallpaper, the Catppuccin theme, the font and the cursor.
          machine.succeed("test -f /etc/wallpaper")
          machine.succeed("test -f /etc/greetd/regreet.toml")
          regreet_toml = machine.succeed("cat /etc/greetd/regreet.toml")
          assert '/etc/wallpaper' in regreet_toml, regreet_toml
          assert "catppuccin-mocha-blue-standard" in regreet_toml, regreet_toml
          assert "Maple Mono NF CN 12" in regreet_toml, regreet_toml

          # Lock screen: noctalia authenticates through the `login` PAM service, which NixOS
          # ships. hyprlock is gone (no package, no PAM service, no config), so there must be
          # no /etc/pam.d/hyprlock any more.
          machine.fail("test -e /etc/pam.d/hyprlock")

          # ReGreet can only start a session it can see: the desktop file has to be in
          # /run/current-system/sw/share, and greetd's unit has to carry that dir in
          # XDG_DATA_DIRS (it inherits nothing from environment.sessionVariables).
          machine.succeed(
              "test -f /run/current-system/sw/share/wayland-sessions/hyprland.desktop"
          )
          machine.wait_for_unit("greetd.service")
          unit = machine.succeed("systemctl cat greetd.service")
          assert "XDG_DATA_DIRS=/run/current-system/sw/share" in unit, unit

          # Noctalia replaced waybar + anyrun + hyprpaper: its config must be in place and
          # the palette must stay Catppuccin, otherwise the desktop silently falls back to
          # the default theme.
          noctalia_conf = machine.succeed("cat /home/l1ang70/.config/noctalia/config.toml")
          assert 'builtin = "Catppuccin"' in noctalia_conf, noctalia_conf
          assert 'path = "/etc/wallpaper"' in noctalia_conf, noctalia_conf
          machine.succeed("su - l1ang70 -c 'command -v noctalia'")
          machine.succeed("su - l1ang70 -c 'command -v luciole'")
          # the shell is a systemd user service bound to the Hyprland session target
          machine.succeed(
              "test -f /home/l1ang70/.config/systemd/user/noctalia.service"
          )

          # the proxy module's hardened service comes up
          machine.wait_for_unit("clash-verge.service")

          # CLI tools from the dev profile actually run
          machine.succeed("gh --version")
          # yazi is a home-manager package, so it lives on the user's profile, not in
          # /run/current-system/sw - hence `su -` here while the tools above are system-wide
          machine.succeed("su - l1ang70 -c 'yazi --version'")
          # Go/Rust state belongs under ~/Devops (fish sets GOPATH/CARGO_HOME/RUSTUP_HOME)
          fish_conf = machine.succeed("cat /home/l1ang70/.config/fish/config.fish")
          assert "$HOME/Devops/go" in fish_conf, fish_conf
          assert "$HOME/Devops/rust/cargo" in fish_conf, fish_conf
          assert "$HOME/Devops/rust/rustup" in fish_conf, fish_conf

          # screenshots go through noctalia now (grim/slurp/satty are not installed), so the
          # IPC surface the binds call has to exist
          machine.succeed("su - l1ang70 -c 'noctalia msg --help'")

          # cc-switch GUI is a home-manager package; just make sure the binary is there
          # (starting it needs a display, which the test VM does not have)
          machine.succeed("su - l1ang70 -c 'command -v cc-switch'")
          # Chrome is a home-manager package; just make sure the binary is there (starting it
          # needs a display, which the test VM does not have)
          machine.succeed("su - l1ang70 -c 'command -v google-chrome'")
          machine.succeed("tectonic --version")
          machine.succeed("kubectl version --client")
          machine.succeed("tree-sitter --version")
          machine.succeed("pi --version")
        '';
      };
    };
}
