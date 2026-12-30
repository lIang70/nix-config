# nix-config

A declarative **NixOS + Hyprland** desktop, expressed as one flake. The compositor, the
desktop shell, the theming, the greeter, the lock screen, the input method, the terminal and
the editor are all described in Nix and rebuilt with a single command — nothing is
hand-installed into `~/.config` and nothing is re-done after a reboot.

```bash
nixos-rebuild switch --sudo --flake .#maco
```

The interesting half of this repo is the desktop: `modules/desktop/` on the system side
(session, portals, audio, fonts, greeter, wallpaper) and `home/l1ang70/` on the user side
(Hyprland's Lua config, Noctalia, fish, Ghostty, Neovim link). The host directory is only an
assembly list, so the desktop is the part that carries over unchanged to another machine.

Flake output: `nixosConfigurations.maco`, user `l1ang70`.

---

## 1. What you get

| Piece           | Choice                              | Notes                                                                                              |
| --------------- | ----------------------------------- | -------------------------------------------------------------------------------------------------- |
| Session         | **Hyprland** + UWSM/systemd         | Lua config in `home/l1ang70/hypr/hyprland.lua`; no `hyprland.conf` any more                        |
| Shell           | **Noctalia**                        | bar + launcher + notifications + wallpaper + clipboard + session menu + lock screen in one process |
| Theme           | **Catppuccin Mocha**                | GTK, icons, cursor, borders, Ghostty, greeter and lock screen share one palette                    |
| Login           | greetd + Noctalia Greeter           | same wallpaper, Catppuccin palette, font and cursor as the session                                 |
| Idle            | hypridle                            | 5 min → lock, 10 min → DPMS off; suspend is commented out (mini PC)                                |
| Terminal        | Ghostty + fish + starship           | prompt and interactive setup ported from an older macOS dotfile set                                |
| Editor          | Neovim                              | config cloned into `~/.config/nvim` at activation, so it stays editable                            |
| Input           | fcitx5 + WowType, keyd              | CapsLock tap = `Ctrl+Space`; single Shift toggles Chinese/English in WowType                       |
| Optional layers | `my.dev.enable`, `my.gaming.enable` | Rust + Docker, and Steam with declarative GE-Proton                                                |

### Look & feel

The pieces that make the desktop look deliberate rather than default:

| What                       | Where                                                              | Notes                                                                                                                         |
| -------------------------- | ------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------- |
| Desktop shell              | Noctalia (`~/.config/noctalia/config.toml`, systemd user service)  | palette `builtin = "Catppuccin"`; templates drive luciole / btop; replaces waybar/anyrun/mako/wofi/wlogout/hyprpaper/hyprlock       |
| Wallpaper                  | `modules/desktop/wallpaper.nix` + Noctalia                         | pinned image at `/etc/wallpaper` (shared with the greeter); dropping `assets/wallpaper.jpg` overrides it without touching Nix |
| GTK theme / icons / cursor | `home/l1ang70/default.nix`                                         | `catppuccin-gtk` (overridden from the default frappe/blue to **mocha**/blue), Papirus-Dark icons, Bibata cursors              |
| Window look                | `hypr/hyprland.lua`                                                | `gaps_out 16`, `border_size 3`, gradient border, `blur size 10 passes 3`                                                      |
| Login screen               | `modules/desktop/greeter.nix`                                      | Noctalia Greeter: same wallpaper, Catppuccin palette, Maple Mono, Bibata cursor; auto-syncs appearance and monitor layout from Noctalia |
| Lock screen                | Noctalia (`noctalia msg session lock`, also hypridle's `lock_cmd`) | hyprlock and its PAM service are gone                                                                                         |

Ghostty keeps its own Catppuccin Mocha theme (`programs.ghostty`), so terminal, bar,
launcher and window borders all use the same palette. To change the accent colour, the
places to touch are `[theme] builtin` in noctalia's `config.toml` (or a community palette),
the `col.active_border` gradient in `hyprland.lua`, and `accents` in the `catppuccin-gtk`
override.

### Keybindings

`SUPER` is the modifier; media and brightness keys are bound to `wpctl` / `playerctl` /
`brightnessctl` directly.

| Keys                        | Action                        | Keys                 | Action           |
| --------------------------- | ----------------------------- | -------------------- | ---------------- |
| `SUPER+T`                   | terminal (Ghostty)            | `SUPER+Q`            | close window     |
| `ALT+SPACE`                 | Noctalia launcher             | `SUPER+SHIFT+Q`      | exit Hyprland    |
| `SUPER+E`                   | luciole (file manager)        | `SUPER+B`            | btop             |
| `SUPER+V` / `SUPER+P`       | toggle float / pseudo-tile    | `SUPER+J`            | toggle split     |
| `SUPER+hjkl` or arrows      | focus                         | `SUPER+SHIFT+arrows` | move window      |
| `SUPER+SHIFT+hjkl`          | preselect split side          | `SUPER+1…6`          | switch workspace |
| `SUPER+SHIFT+1…6`           | move window to workspace      | `SUPER`+wheel        | cycle workspaces |
| `SUPER+RETURN`              | fullscreen                    | `SUPER+SHIFT+RETURN` | maximize         |
| `SUPER+C`                   | clipboard panel               | `SUPER+ESC`          | lock session     |
| `SUPER+S` / `SUPER+A`       | screenshot region / screen    | `SUPER+SHIFT+ESC`    | session menu     |

Windows are moved and resized with the mouse: `SUPER`+drag moves, `SUPER`+right-drag resizes.
There is no `resizeactive` keybind on purpose.

---

## 2. Layered structure

```
flake.nix                     # entry point: inputs + hostFacts + nixosConfigurations.maco
├── hosts/maco/               # host layer: assembly only, no actual config
│   ├── default.nix           #   which capabilities this machine has + feature switches
│   └── hardware-configuration.nix   # generated by nixos-generate-config, do not edit
├── modules/                  # system layer (everything that needs root)
│   ├── core/                 #   nix settings, locale + fcitx5 (WowType), users + fish
│   ├── hardware/             #   capabilities, one file per thing the board has
│   │   ├── cpu/amd.nix       #     CPU family (imports the nixos-hardware profile)
│   │   ├── gpu/amd.nix       #     GPU stack, 32-bit Mesa, Vulkan tooling
│   │   ├── network.nix       #     NetworkManager + firmware + NIC quirks
│   │   └── bluetooth.nix
│   ├── desktop/              #   hyprland session/portal, noctalia prereqs, pipewire,
│   │                         #   fonts, flatpak, greeter, keyd, wallpaper
│   └── profiles/             #   feature switches: my.dev.enable / my.gaming.enable
├── home/l1ang70/             # user layer (home-manager)
│   ├── default.nix           #   user packages, fish, ghostty, noctalia config, nvim link
│   ├── starship.toml         #   prompt config (ported from macOS)
│   └── hypr/                 #   the Hyprland config itself (Lua) + hypridle
└── assets/wallpaper.jpg      # desktop wallpaper (skipped automatically if missing)
```

Three meanings of "layered":

1. **Directory layering** — the tree above.
2. **Module merge layering** — the NixOS module system collects every module and merges
   them by priority: `mkDefault` < plain assignment < `mkAfter` < `mkForce`. Two plain
   assignments to the same option at the same priority are an error, so "lower layer
   provides the default, upper layer overrides" is always safe.
3. **Scope layering** — system layer (kernel/drivers/services/session) vs user layer
   (dotfiles/user packages) vs program layer (`programs.*`). Hyprland spans the first two:
   session files and portals must live in the system layer, `hyprland.lua` lives in the
   user layer.

**Adding a second machine** = create `hosts/<name>/default.nix`, add one
`nixosConfigurations.<name>` entry in `flake.nix`, and reuse `modules/` and `home/`.
The desktop does not have to be duplicated.

---

## 3. First-time installation

### 1. Install a minimal system

Boot the NixOS ISO from USB → partition with the graphical installer → **do not install a
desktop yet**; network access and a login shell are all you need.

```bash
# check that the hardware is recognised
lspci -nn | grep -iE 'vga|3d|net'
lsusb | grep -iE 'goodix|fpc'   # fingerprint reader: almost certainly unsupported, skip it
```

### 2. Generate hardware-configuration.nix

```bash
sudo nixos-generate-config --show-hardware-config \
  > ~/nix-config/hosts/maco/hardware-configuration.nix
```

(Still inside the ISO: `sudo nixos-generate-config --root /mnt`, then
`cp /mnt/etc/nixos/hardware-configuration.nix ~/nix-config/hosts/maco/`.)

> The committed `hosts/maco/hardware-configuration.nix` already contains the output for
> this machine, so a fresh clone builds as-is. Regenerate it only after a hardware change
> (new disk, different partition layout, ...) — or replace `hosts/maco/` entirely when you
> are installing on a different machine.

### 3. Clone the repo and build

```bash
git clone <this-repo> ~/nix-config
cd ~/nix-config
git add -A && git commit -m "init: maco"    # flakes require a clean git tree

# day-to-day command (--sudo: only the activation step runs as root, which avoids
# "Git tree ... is owned by ..." errors about the checkout)
nixos-rebuild switch --sudo --flake .#maco

# installing onto a mounted disk from the ISO:
sudo nixos-install --flake /mnt/home/l1ang70/nix-config#maco
```

> If you hit `Git tree ... is owned by 'l1ang70' but current user is 'root'`, you simply
> forgot `--sudo`. If you really want plain `sudo nixos-rebuild`, either run
> `git config --global --add safe.directory /home/l1ang70/nix-config` for root, or move
> the repo to `/etc/nixos` (owned by root).

### 4. Log in

greetd + Noctalia Greeter → pick the `Hyprland` session → `SUPER+T` opens a terminal.

---

## 4. Day-to-day commands

| Goal                    | Command                                                   |
| ----------------------- | --------------------------------------------------------- |
| Apply changes           | `nixos-rebuild switch --sudo --flake .#maco`              |
| Build without switching | `nixos-rebuild build --flake .#maco`                      |
| Roll back the system    | `sudo nixos-rebuild switch --rollback`                    |
| Upgrade inputs          | `nix flake update` → rebuild                              |
| Clean old generations   | `sudo nix-collect-garbage --delete-older-than 14d`        |
| Look up options         | <https://mynixos.com> or `nixos-option services.pipewire` |

A rollback only covers system generations — it **cannot** roll back your own flake, so
`git commit` after every change.

---

## 5. CI

`.github/workflows/check.yml`, running on `ubuntu-latest` (x86_64-linux):

| job           | what it does                                                                                     | blocks merges                 |
| ------------- | ------------------------------------------------------------------------------------------------ | ----------------------------- |
| `hosts`       | `nix eval --json --apply builtins.attrNames .#nixosConfigurations` → the matrix for `eval`       | yes                           |
| `eval <host>` | `nix flake check` (nixosConfigurations + module merging) → a separate eval of `toplevel.drvPath` | yes                           |
| `format`      | `nixfmt --check`                                                                                 | yes                           |
| `lint`        | `statix` / `deadnix`                                                                             | yes                           |
| `ci`          | aggregate: fails unless every job above succeeded                                                | yes (the only required check) |

Branch protection on `main` requires the single check `ci`, not individual job names: the
`eval` matrix grows with every host in `flake.nix`, so a list of job names would go stale.

The host list is **derived from the flake**, so a new `nixosConfigurations.<name>` shows up in CI
without touching the workflow. Every matrix job only evaluates (`nix flake check --no-build`
plus a separate `toplevel.drvPath` evaluation); nothing is built, so it finishes in well under a
minute instead of pulling the whole Steam closure.

There is also a weekly scheduled run so breaking changes in upstream nixpkgs /
home-manager surface before the next rebuild does.

> The most common first red CI run is an option that does not exist in your pinned nixpkgs
> (for example `programs.hyprland.withUWSM`) — delete the offending line, which is exactly
> the value CI provides.

---

## 6. Conventions

- New features go into `modules/profiles/*.nix` as a `my.<x>.enable` switch; do not pile
  configuration into the host.
- Desktop behaviour belongs in `modules/desktop/` (system side) or `home/l1ang70/` (user
  side); machine-specific settings stay in `modules/hardware/`, shared preferences in
  `modules/core/`.
- Never hand-edit `hardware-configuration.nix` (regenerating it overwrites your edits).
- `flake.lock` must be committed.

### Localisation, shells and toolchains

- System locale is `en_US.UTF-8`; `LC_*` stay `zh_CN.UTF-8` so dates/numbers/paper sizes
  follow local conventions (`modules/core/locale.nix`).
- **Input method**: fcitx5 + **WowType** (`inputs.wowtype`, tracking upstream main past
  v0.7.18 for the 2026.12.04.8 lexicon data fix; built against the same nixpkgs for matching
  fcitx5 ABI). `modules/core/locale.nix`
  empties fcitx5's `AltTriggerKeys`, so single Shift belongs to WowType (中英/译); a CapsLock
  tap (`Ctrl+Space`) still switches the input method group, and `[` / `]` move to the
  previous/next candidate (fcitx5 `PrevCandidate` / `NextCandidate` global hotkeys;
  `PickChar=False` is set in `~/.config/fcitx5/conf/wowtype.conf` so WowType's default
  「以词定字」does not steal `[` / `]`). On first use, open
  `wowtype-config` ("WowType 设置") once to enable the custom `wowtype-rounded` /
  `wowtype-rounded-dark` Classic UI themes (in `home/l1ang70/fcitx5/themes/`; upstream's
  classicui themes are square and opaque because only its GNOME Shell panel rounds corners)
  and font `Maple Mono NF CN 12` — it does not overwrite an existing custom theme. Optional
  万象拼音 lexicon can be downloaded from the same settings page.
  `modules/core/locale.nix` puts the fcitx5 profile and Shift default in `/etc/xdg/fcitx5`,
  and activation keeps `~/.config/fcitx5` / `~/.config/fcitx5/conf` / `~/.local/share/wowtype`
  as user-writable directories, so WowType's settings GUI writes `~/.config/fcitx5/conf/wowtype.conf`
  and `~/.config/fcitx5/conf/classicui.conf` normally; custom phrases live in
  `~/.local/share/wowtype/custom.tsv`. Upgrade with `nix flake update wowtype` (the in-app
  updater only notifies on NixOS). After a rebuild that changes the addon, restart fcitx5
  with `fcitx5 -r -d` (or log out and back in): a running daemon keeps the previous
  generation's addon directory loaded. Old Rime config and dictionaries are intentionally
  not migrated: activation removes the stale `~/.local/share/fcitx5/rime` directory.
- Shell is **fish** (`modules/core/users.nix` + `home/l1ang70/default.nix`). The interactive
  setup and `starship.toml` were ported from the macOS dotfiles; Homebrew paths, Docker
  Desktop and OrbStack init are intentionally dropped, and `pyenv`/`fnm` are only wired up
  when they are installed.
- Flatpak comes from `services.flatpak.enable` (`modules/desktop/flatpak.nix`), not from
  `environment.systemPackages`; add Flathub once with
  `flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo`.
- **Rust** uses `rustup` from the `nixpkgs-unstable` pin because `my.dev.enable = true`
  (1.29.4, versus 1.29.3 on `nixos-26.11`). rustup owns `rustc`,
  `cargo`, `rust-analyzer`, `rustfmt` and `clippy`; projects can pin a toolchain with
  `rust-toolchain.toml`, and MSRV checks use `cargo +<version>`. Nix still supplies native
  build dependencies such as OpenSSL headers and the standalone `cargo-deny` package. Toolchains
  and components are mutable state under `~/Devops/rust/rustup`, not Nix generations: select the
  default with `rustup default <version>` and install components such as `rust-analyzer` with
  `rustup component add`.
- **Containers are Docker only** (`virtualisation.docker` in `modules/profiles/dev.nix`,
  user in the `docker` group). Podman is deliberately not enabled. The `docker` group is
  root-equivalent — that is the price of not prefixing every command with `sudo`.
  `docker-compose` is installed as a package, and `home/l1ang70/default.nix` also links it
  into `~/.docker/cli-plugins` so both `docker compose` and `docker-compose` work.
- **Proton (Steam)**: Valve's Proton is switched on inside the Steam GUI (_Settings_ →
  _Compatibility_ → "Enable Steam Play for all other titles"), per game under _Properties_ →
  _Compatibility_. GE-Proton is provided declaratively by
  `programs.steam.extraCompatPackages` in `modules/profiles/gaming.nix`, so protonup-qt is not
  needed; `nix flake update` bumps the GE version.
- **`withUWSM = true`**: if it complains that the option does not exist, your nixpkgs does
  not have it yet — drop that line.
- **Neovim 0.13.0** comes from the `nixpkgs-unstable` pin in `modules/core/nix.nix`:
  nixpkgs 26.11 still ships 0.12.7. Move it back to `pkgs.neovim` once
  `nix eval nixpkgs#neovim.version` reports 0.13 on the stable pin. The config itself is a
  git checkout in `~/.config/nvim`, so its plugins move with `:Lazy update` inside nvim,
  not with a rebuild.
- **pi** comes from the `pi` flake input because nixpkgs does not package it: upgrade with
  `nix flake update pi` + rebuild. `pi update self` cannot write to the read-only store
  (`pi update --extensions` / `--models` still work, they only touch `~/.pi`).

---

## 7. Hardware notes (read only if you are adapting this to your own machine)

Nothing here is required to understand the desktop; it is the pile of machine-specific
knowledge that `modules/hardware/` encodes, kept so it does not have to be rediscovered.

### How hardware differences are expressed

Three layers, in order of preference:

1. **Assembly list** — `hosts/<name>/default.nix` imports exactly the capability modules
   that board needs (`cpu/amd.nix`, `gpu/amd.nix`, `network.nix`, ...). Different hardware
   means a different import list, never an `if` on hardware.
2. **`hostFacts`** — plain data in `flake.nix` (`name`, `laptop`, `cpu`, `gpu`), handed to
   every module through `specialArgs`. Use it for small differences:
   `services.upower.enable = hostFacts.laptop;`. Available in home-manager modules too.
3. **Capability modules** — one concern per file, each free to import its own
   `nixos-hardware` profile (`inputs.nixos-hardware.nixosModules.common-cpu-amd`).

What is deliberately _not_ done: probing hardware at evaluation time
(`builtins.readFile /sys/...`). It evaluates to whatever machine runs `nix flake check`
(your CI runner!), breaks remote builds and binary-cache reuse. The committed
`hardware-configuration.nix` is the only hardware snapshot, and it is generated once by
`nixos-generate-config`. If you ever want finer-grained detection, use
[`nixos-facter`](https://github.com/nix-community/nixos-facter)
(`hardware.facter.reportPath = ./facter.json;`, already in nixpkgs).

### Quirks of the reference machine

- **i226-V link drops**: `modules/hardware/network.nix` keeps a commented-out
  `pcie_aspm=off` workaround.
- **WiFi card model**: varies by production batch (MT7921/MT7922 or AX200/AX210). 26.11 ships
  drivers for all of them, but confirm with `lspci -nn | grep -i net` first. The firmware
  itself is not free, so `network.nix` sets `hardware.enableRedistributableFirmware`; without
  it the card appears in `lspci` but `dmesg` complains about a missing `*.ucode`.
- **WiFi link drops**: same PCIe power-management family as the i226-V issue. `network.nix`
  keeps a commented-out `options iwlwifi power_save=0`.
- **Top-mounted fingerprint reader (Windows Hello)**: Goodix devices are basically a dead
  end on Linux; `fprintd` does not support them.
- **Audio**: Phoenix/Hawk Point need `sof-firmware` (already enabled in
  `desktop/audio.nix`). If the microphone or jack detection misbehaves, check
  `dmesg | grep -i sof`.
- **780M hardware decoding**: the `video`/`render` groups are mandatory (already set in
  `core/users.nix`), otherwise browsers fall back to software decoding.
- **OCuLink eGPU**: advanced tinkering, do not start there.
