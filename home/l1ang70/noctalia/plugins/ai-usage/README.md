# AI Usage

Provider-aware Noctalia usage monitor. One bar capsule, one panel, and a single
poller that owns every network/CLI query.

## Providers

| Provider | Source | Kind |
| --- | --- | --- |
| DeepSeek | `GET https://api.deepseek.com/user/balance` | HTTP balance |
| Volcengine Ark | `arkcli usage plan --format json` | CLI quota snapshot |

The provider list lives in `providers.luau`. Adding a provider means adding one
registry entry and one fetch function in `service.luau`; the bar and panel read
the registry and do not hard-code a provider list.

## Layout

- `service.luau` — polls all enabled providers, publishes
  `aiusage.providers` (map) and `aiusage.order`.
- `bar.luau` — one capsule, selected by **Provider**.
- `panel.luau` — provider tabs; clicking a tab switches the detail card.
- `providers.luau` — shared metadata/registry.

Each provider publishes:

```lua
aiusage.providers.deepseek = {
  id = "deepseek",
  status = "ok",           -- ok | stale | empty | error | unconfigured | disabled | loading | auth_required | not_installed
  enabled = true,
  configured = true,
  balance = 121.63,
  currency = "CNY",
  wallets = { ... },
  updated_at = "12:31",
}
```

## Settings

**Provider** selects the only capsule’s provider and expands that provider’s
configuration fields. Enable or disable each provider independently with its
own toggle.

| Key | Default | Meaning |
| --- | --- | --- |
| `provider` | `deepseek` | `deepseek` or `ark`; also selects the configured fields |
| `enable_deepseek` | `true` | Poll DeepSeek and allow it in the UI |
| `deepseek_api_key` | empty | Optional inline key |
| `low_balance_threshold` | `10.0` | Error color below this balance |
| `enable_ark` | `true` | Poll `arkcli` and allow it in the UI |
| `arkcli_path` | empty | Absolute path override |
| `ark_product` | `auto` | `agent-plan`, `coding-plan`, team variants, or auto |
| `ark_window` | `worst` | `5h`, `session`, `weekly`, `monthly`, or busiest |
| `refresh_minutes` | `5` | Poll interval |

Clicking the capsule opens the panel at that provider. Right-clicking the
capsule refreshes all providers.

## Requirements

- Noctalia plugin API 47+
- `arkcli` for Ark: `npm install -g --prefix ~/.local @volcengine/ark-cli@latest`
- A DeepSeek API key for DeepSeek

## Ark login

ArkCLI uses browser SSO; no AK/SK is needed.

```bash
arkcli auth login
arkcli auth status
arkcli usage plan
```

The service looks for `arkcli` in `PATH`, then falls back to
`~/.local/bin/arkcli`.

## DeepSeek key

The service tries, in order:

1. **DeepSeek API key** in the plugin settings
2. `~/.config/noctalia/secrets/deepseek` (recommended; `chmod 600`)
3. `DEEPSEEK_API_KEY` in the Noctalia process environment

The key never enters the Nix store.

## Development

```bash
noctalia plugins lint .
ln -sfn "$PWD" ~/.local/share/noctalia/plugins/ai-usage
noctalia msg plugins enable l1ang70/ai-usage
```

`.luau` entries hot-reload after edits; `plugin.toml` changes need a config
reload. Logs go to the Noctalia user journal:

```bash
journalctl --user -u noctalia -f
```

## Limitations

- DeepSeek returns a **balance**, not 5h/7d/30d quota windows.
- Ark requires a valid ArkCLI SSO session; the plugin never reads `~/.arkcli`
  internals.
- Ark CodingPlan exposes percentages only; AgentPlan also includes absolute
  used/total values.
- The panel cannot write plugin settings; provider enable/config is done in the
  Noctalia settings window. Tabs only switch the displayed provider.
