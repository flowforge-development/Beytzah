# Beytzah · ביצה

**This is a public repo of software components between friends** — bits we
actually use ourselves and find genuinely useful. It exists so friends (and
anyone else who finds a piece useful) can grab it. Not polished product; the
parts we keep reaching for, kept in public instead of a drawer.

A shared **software LEGO box** — small, general-purpose, single-file components
that snap into any machine. Each piece is one script, does one job, documents
itself with `-h`, and composes with every other piece.

The name is Hebrew for *egg* — the box where we keep the good parts.

## Layout

- repo root — the core, shared pieces (the table below)
- `Ben/` — Ben's personal components
- `Damian/` — Damian's personal components

## Installing

Clone, then self-bootstrap (installs every piece onto your `PATH` as its
simple name — no extension):

```sh
git clone https://github.com/flowforge-development/Beytzah
cd Beytzah
./addcmd.sh addcmd.sh status.sh nosleep.sh
```

That puts `~/.local/bin` on your `PATH` (appends to `~/.bashrc` if missing)
and symlinks each script there, so you can just run:

```sh
status pdb:verse_vectors.db proc:build   # status anything
nosleep start
addcmd foo.py
```

## The pieces

| command | file | what it does |
|---|---|---|
| `addcmd` | `addcmd.sh` | installs ANY script (`.sh` `.py` `.rb` …) onto the `PATH` as its simple name; `-c` copies, `-r` removes, `-l` lists, `-h` helps |
| `status` | `status.sh` | universal prober: files (size/growth/age), dirs, processes (name or pid), systemd units, URLs, sqlite row counts, or any shell probe; watch mode `-w`, JSON `-j`, quiet `-q` |
| `nosleep` | `nosleep.sh` | holds `systemd-inhibit` (sleep + idle + lid) so long jobs finish; `start`/`status`/`stop` |

## Ophanim — the desktop body

Ezekiel 1: wheels within wheels, rims full of eyes, that go straight forward and
turn not. That is the design brief: **see, move, and go where you are aimed.**

`ofan` is the front door. The rule it enforces is the whole point:

> **Structured interface first, pixels last.** If an app speaks CDP, read its
> DOM — exact text, exact element boxes, no OCR, no coordinate guessing. Take a
> screenshot only when nothing else can answer.

Everything reports geometry with the image, because a screenshot without its
origin is a lie waiting to become a misclick.

| command | file | what it does |
|---|---|---|
| `ofan` | `ofan` | dispatcher: `state` `see` `win` `dom` `move` `click` `type` `pos` `wheel` `doctor` `selftest`; `--json` gives one envelope, exit codes are a taxonomy |
| `shot` | `shot` | screenshot with real client geometry: `--window PAT`, `--active`, `-w`, `--crop`, `--cursor`, `--json`; appends to a shot ledger |
| `wm` | `wm` | window control via KWin scripting: `list`, `geom`, `active`, `focus` (unminimize + activate) |
| `cdp` | `cdp` | Chromium/Electron DevTools: `tabs`, `text`, `eval`, `click CSS`, `fill`, `type`, `scroll`, `shot`; refuses to guess between multiple endpoints |
| `mouse` | `mouse` | closed-loop absolute move from real cursor position; `click left/right/middle`; `type` |
| `wheel` | `wheel` | scroll notches via a short-lived uinput device (no daemon) |
| `cursorpos` | `cursorpos` | the real pointer position from KWin, one probe, `X Y` |
| `screen` | `screen` | monitor geometry for coordinate math |
| `doctor` | `doctor` | read-only check of every dependency; `body: ready` or a named failure |
| `selftest` | `selftest` | proves the body: 3 points ≤2 px, capture geometry match, window control; `--live` to run, dry by default |

Needs KDE Plasma 6 (KWin scripting), `ydotool`, `spectacle`, ImageMagick, `jq`,
and python3 with `websockets` for `cdp`.

### Next

- **Human-mouse layer** — paths and timing that match a human hand, so automated
  and manual sessions are indistinguishable. Minimum-jerk path, Fitts's-law
  duration, log-normal dwell. Humanize the path, never the result: the closed
  loop still lands within 2 px. Details in `friction.md` F31.
- **Drag** — `mouse down/up` so press-hold-release exists at all.
- **Wheel verification** — device works; scroll not yet observed in an app.
- **OCR / AT-SPI** — text for native apps, where CDP cannot reach.

## House rules

- **One file, one job.** If a piece starts doing two jobs, split it.
- **`-h` is mandatory.** Every piece prints its own help and exits 0.
- **No secret keys, no daemons, no install wizards.** Stock POSIX tools only
  (the sqlite probe uses python3 and says so).
- **Probe, don't assume** — auto-detect input shapes (same spirit as `status.sh`).
- `set -u` everywhere; exit codes mean something (so pieces compose in scripts).

PRs welcome for new pieces — bring a `-h` and a one-line addition to this table.
