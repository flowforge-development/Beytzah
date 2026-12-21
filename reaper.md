# reaper — window rule log + open/close rules

`reaper` closes or opens applications from a **window rule log** and a set of
rules. It knows nothing about your desktop environment: a `window_probe`
command tells it what windows exist, and each rule has shell commands to
check / open / close its application. Wire whatever your DE needs.

```sh
addcmd reaper
reaper                    # run once (cron / systemd timer)
reaper --dry-run          # show what would happen, touch nothing
reaper probe              # print normalized windows from the probe
reaper init               # write a starter config
reaper -h
```

Default config: `~/.config/reaper/config.json` (override `-c PATH` or
`REAPER_CONFIG`). Everything — log paths, refresh interval, probe, rules — is
in that file.

## Config

```json
{
  "log": {
    "path": "~/.local/state/reaper/window.log",
    "state": "~/.local/state/reaper/state.json",
    "refresh_days": 60,
    "refresh_mode": "rotate"
  },
  "window_probe": "command that prints windows",
  "rules": [
    {
      "name": "equibop-cull",
      "action": "close",
      "match": {"class": "^equibop$"},
      "grace_seconds": 3600,
      "cooldown_seconds": 300,
      "running": "pgrep -f '^(/opt/Equibop/equibop|/usr/bin/equibop)( |$)' >/dev/null",
      "skip_if": "equibop-in-vc",
      "close": "pkill -TERM -f '^(/opt/Equibop/equibop|/usr/bin/equibop)( |$)' || true; sleep 2; pkill -KILL -f '^(/opt/Equibop/equibop|/usr/bin/equibop)( |$)' || true"
    },
    {
      "name": "keep-notes-open",
      "action": "open",
      "match": {"class": "^obsidian$"},
      "grace_seconds": 120,
      "cooldown_seconds": 300,
      "running": "pgrep -x obsidian >/dev/null",
      "open": "obsidian &"
    }
  ]
}
```

Fields:

| field | meaning |
|---|---|
| `log.path` | append-only JSONL window rule log |
| `log.state` | per-rule last-seen / present / absent / action state |
| `log.refresh_days` | refresh interval; default `60` (two months) |
| `log.refresh_mode` | `rotate` → rename to `window.log.1`, or `truncate` |
| `window_probe` | shell command that prints the current/surfaced windows |
| `rules[].name` | unique rule name |
| `rules[].action` | `close` or `open` |
| `rules[].match` | map of field → regex (`class`, `title`, `id`, `app`); case-insensitive |
| `rules[].grace_seconds` | close: unseen this long before closing; open: absent this long before opening |
| `rules[].cooldown_seconds` | minimum time between actions for this rule |
| `rules[].running` | optional shell command; exit 0 = app/window is present |
| `rules[].skip_if` | optional shell command run before an action; exit 0 = skip the action this run (e.g. don't close while in a call) |
| `rules[].close` | shell command for `close` |
| `rules[].open` | shell command for `open` |
| `rules[].enabled` | optional; default `true` |

### Rule semantics

- **`close`** — if the app is running (`running` if given, else assume true)
  and no window matching `match` has been observed for `grace_seconds`, run
  `close`. When the app is not running, state resets.
- **`open`** — if the app/window is absent for `grace_seconds` (presence =
  `running` if given, else a matching window in the probe), run `open`.
  `cooldown_seconds` prevents relaunch storms.
- **`skip_if`** — runs only when the rule would take an action. Exit 0
  suppresses the action (`action: "skipped"`, `skipped_by: "skip_if"`) and
  leaves `last_action` untouched, so the rule retries on the next run; any
  non-zero exit lets the action proceed. `--dry-run` still evaluates it and
  reports `skipped` without running the action.
- Every run appends one JSONL row to `log.path` with the probed windows and
  each rule's result. The log refreshes every `refresh_days` (default 60
  days): `rotate` keeps one `.1` backup; `truncate` clears it.

## Window probe contract

`window_probe` prints **normalized windows**. Accepted shapes:

- JSON array: `[{"class":"firefox","title":"Inbox","id":"...","app":"..."}]`
- JSONL: one object per line
- TSV: `class<TAB>title[<TAB>id[<TAB>app]]`

`cls` / `cap` are accepted as aliases for `class` / `title`. The probe can
return only **surfaced** windows (active/topmost/focused) or all windows —
whatever your rules mean by “observed.”

### KDE / Ophanim

```sh
{ ofan win active; ofan win under; } \
  | jq -c 'select(.ok) | .data | {class:.cls, title:.cap, id:.id}' \
  | sort -u
```

### X11 (`wmctrl`)

```sh
wmctrl -lx | awk '{cls=$3; $1=$2=$3=$4=""; sub(/^ +/,""); print cls "\t" $0}'
```

### Hyprland

```sh
hyprctl clients -j | jq -r '.[] | [.class, .title, .address] | @tsv'
```

### Sway / i3

```sh
swaymsg -t get_tree | jq -r '
  .. | objects | select(.type == "con")
  | [ (.app_id // .window_properties.class // ""), (.name // ""), (.id | tostring) ]
  | @tsv'
```

## Cron

```cron
*/5 * * * * reaper >> ~/.local/state/reaper/cron.log 2>&1
```

`reaper` exits `2` on config/probe errors, `0` otherwise. `--dry-run` never
executes open/close commands and never writes state or log.
