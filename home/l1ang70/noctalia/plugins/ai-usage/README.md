# AI Usage

Provider-aware Noctalia usage monitor. One bar capsule, one panel, and a single
poller that owns every network/CLI query.

## Providers

| Provider | Source | Kind |
| --- | --- | --- |
| DeepSeek | `GET https://api.deepseek.com/user/balance` | HTTP balance |
| Volcengine Ark | `arkcli usage plan --format json` | CLI quota snapshot |
| Bailian Token Plan | `bl usage token-plan --output json` | CLI quota snapshot |
| Kimi Code | `GET https://api.kimi.com/coding/v1/usages` | HTTP plan quota |

The provider list lives in `core/registry.luau`. Adding a provider means adding
a `providers/<id>/` module trio, one explicit entry in the registry, and one
entry in the bar/panel dispatch maps. The registry is the source of truth for
order, metadata and enabled state.

## Layout

```text
ai-usage/
├── plugin.toml
├── service.luau          # service lifecycle wrapper
├── bar.luau              # bar widget callbacks
├── panel.luau            # panel callbacks
├── translations/
│   ├── en.json
│   └── zh-Hans.json
├── core/
│   ├── state.luau        # state key constants
│   ├── registry.luau     # explicit provider list, order and metadata
│   ├── store.luau        # provider snapshots and state publication
│   ├── poller.luau       # scheduling and refresh lifecycle
│   ├── format.luau       # shared text/color formatting
│   └── windows.luau      # best/worst window selection
├── providers/
│   ├── deepseek/{provider,bar,panel}.luau
│   ├── ark/{provider,bar,panel}.luau
│   ├── bailian/{provider,bar,panel}.luau
│   └── kimi/{provider,bar,panel}.luau
└── ui/
    ├── common.luau       # reusable panel UI
    ├── bar.luau          # provider selection and bar dispatch
    └── panel.luau        # panel shell and provider card dispatch
```

- `service.luau` wires the poller lifecycle, which polls all enabled providers
  and publishes `aiusage.providers` (map) and `aiusage.order`.
- `bar.luau` renders one capsule, selected by **Provider**.
- `panel.luau` renders provider tabs; disabled providers are hidden and clicking
  a tab switches the detail card.
- Each `providers/<id>/provider.luau` owns that provider's metadata, initial
  state and `refresh(store)`; `bar.luau` and `panel.luau` beside it own its
  rendering.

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
| `provider` | `deepseek` | `deepseek`, `ark`, `bailian`, or `kimi`; also selects the configured fields |
| `enable_deepseek` | `true` | Poll DeepSeek and allow it in the UI |
| `deepseek_api_key` | empty | DeepSeek key (secret setting) |
| `low_balance_threshold` | `10.0` | Error color below this balance |
| `enable_ark` | `true` | Poll `arkcli` and allow it in the UI |
| `arkcli_path` | empty | Absolute path override |
| `ark_product` | `auto` | `agent-plan`, `coding-plan`, team variants, or auto |
| `ark_window` | `worst` | `5h`, `session`, `weekly`, `monthly`, or busiest |
| `enable_bailian` | `true` | Poll `bl` and allow Bailian in the UI |
| `bl_path` | empty | Absolute path override |
| `bailian_window` | `worst` | `5h`, `weekly`, `monthly`, or busiest |
| `enable_kimi` | `true` | Poll Kimi Code and allow it in the UI |
| `kimi_api_key` | empty | Kimi Code `sk-kimi-...` key (secret setting) |
| `kimi_region` | `cn` | `cn` for kimi.com, `global` for kimi.ai |
| `kimi_window` | `worst` | `5h`, `weekly`, `monthly`, or busiest |
| `refresh_minutes` | `5` | Poll interval |

Clicking the capsule opens the panel at that provider. Right-clicking the
capsule refreshes all providers.

## Requirements

- Noctalia plugin API 47+
- `arkcli` for Ark: `npm install -g --prefix ~/.local @volcengine/ark-cli@latest`
- `bl` for Bailian: `npm install -g --prefix ~/.local bailian-cli`
- A Kimi Code `sk-kimi-...` key for Kimi (no CLI required)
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

## Bailian Token Plan login

The Bailian CLI (`bl`) owns the console session; the plugin only runs
`bl usage token-plan --output json` and never reads or stores a token.

```bash
npm install -g --prefix ~/.local bailian-cli
bl auth login --oauth          # or: bl auth login --console
bl auth status
bl usage token-plan --output json
```

The service looks for `bl` (or `bailian`) in `PATH`, then falls back to
`~/.local/bin/bl`. Set **bl path** if the binary lives elsewhere. A Token Plan
API key is for model calls, not for this usage query; use the console/OAuth
login.

## Kimi Code

Kimi Code is queried over HTTP, with no CLI dependency. Create an
`sk-kimi-...` key in the **Kimi Code console**, not in the Kimi Open Platform:

```text
https://www.kimi.com/code/console
```

Global accounts use `https://www.kimi.ai/code/console` and the
`api.kimi.ai` endpoint. Set the key and region in the plugin settings; the key
is stored as a secret setting.

The service calls:

```text
GET https://api.kimi.com/coding/v1/usages
```

It reads the rolling 5-hour window, weekly/monthly windows when reported, and
reset times. Kimi does not expose absolute token allowances, so the panel shows
percentages only.

If a provider is disabled, its tab is hidden from the panel.

## DeepSeek key

Set the key in the plugin settings (`deepseek_api_key`, `secret = true`). It is
stored in Noctalia's own settings and excluded by
`noctalia config export --credentials omit`.

As a fallback for headless/service environments, the service also reads
`DEEPSEEK_API_KEY` from the Noctalia process environment. The key never enters
the Nix store.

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
- Bailian Token Plan exposes ratios and reset times only; missing windows mean
  no data (possibly unlimited), not 0%.
- Kimi Code reports window percentages, not absolute token balances.
- Disabled providers are hidden from the panel tabs; the bar falls back to the
  first enabled provider.
- The panel cannot write plugin settings; provider enable/config is done in the
  Noctalia settings window. Tabs only switch the displayed provider.
