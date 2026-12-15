# decay — exponential decay accumulator

**What it is called:** an **exponential decay accumulator** — also a **leaky
integrator**, an **exponentially weighted moving sum** (EWMS), or an
exponentially weighted estimate with a **forgetting factor** λ. With separate
pass/fail evidence it is a **decayed evidence** / forgetting-factor
Beta-Binomial ledger. It is a kind of exponential smoothing, but it is **not
normalization**: nothing is divided by a total and old mass is not preserved.
Old mass is multiplied down by a fixed fraction each step.

## The math

For every channel \(c\) with decay factor \(\lambda_c\), \(0 < \lambda_c \le 1\):

```text
on each event:
    for every known channel c:
        S_c ← λ_c · S_c
        F_c ← λ_c · F_c
    for every channel c named by the event (plus "(all)"):
        pass → S_c ← S_c + 1
        fail → F_c ← F_c + 1

offset_c = S_c − F_c
```

- `S_c` is decayed pass weight, `F_c` is decayed fail weight.
- `offset_c` is a signed ability offset centered on 0, not a counter.
- The absolute amount lost each step is `(1 − λ_c) · S_c` or
  `(1 − λ_c) · F_c` — **a bigger accumulated part decays harder in absolute
  terms**, while the fractional decay stays constant.
- Decay is **per channel**: each tag/channel has its own `S_c`, `F_c`, and
  optional its own `λ_c`.
- The **raw event log is never rewritten**. `decay` replays the log and
  derives the current decayed state; old events stay recorded in the log.
- An outcome of `0` is a pure **decay tick** (decays every channel, adds
  nothing).
- With ±1 events and one λ, the offset is bounded by ±`1/(1-λ)`
  (λ = 0.9 → ±10). Many rapid wins saturate instead of counting forever.

Example at λ = 0.9:

```text
event 1: pass  → S=1.0  F=0.0  offset=+1.0
event 2: fail  → S=0.9  F=1.0  offset=-0.1
event 3: pass  → S=1.81 F=0.9  offset=+0.91
```

A great run fades as new evidence arrives; a bad run fades the same way.

## Install

```sh
addcmd math/decay.py     # installs the `decay` command
```

## CLI

```sh
decay [OPTIONS] [FILE ...]
```

Reads stdin if no file (or `-`) is given.

```sh
decay --help
decay notes.tsv
decay --gymlab ~/.local/state/gymlab/d-gym.tsv
decay --gymlab --format value --channel '(all)' ~/.local/state/gymlab/d-gym.tsv
decay --format json --decay 0.95 events.tsv
decay --channel-decay '#write=0.95' --gymlab ~/.local/state/gymlab/d-gym.tsv
```

Options:

| option | meaning |
|---|---|
| `--decay X` | default decay per event step, `0 < X <= 1` (default `0.9`) |
| `--channel-decay NAME=X` | per-channel decay override (repeatable) |
| `--gymlab` | force gymlab TSV input |
| `--format text\|tsv\|json\|value` | output shape (default `text`) |
| `--channel NAME` | channel for `--format value` (default `(all)`) |
| `--header` | include header for `--format tsv` |
| `--round N` | decimals for text/value (default 3) |

## Input formats

Blank lines and `#` comments are ignored.

**gymlab TSV** (auto-detected, or `--gymlab`):

```text
timestamp<TAB>task<TAB>pass|fail<TAB>tag1,tag2,...
```

Each tag becomes channel `#tag`; every event also updates `(all)`.

**Generic TSV:**

```text
channel1,channel2<TAB>outcome
alpha<TAB>pass
alpha,beta<TAB>-1
alpha<TAB>0          # decay tick
```

Outcomes: `pass/fail`, `win/loss`, `true/false`, `yes/no`, `+1/-1`, or a
number. For a number, positive adds to pass weight, negative adds `|x|` to
fail weight.

**JSON line:**

```json
{"channels": ["alpha", "beta"], "outcome": "pass"}
{"channels": ["alpha"], "outcome": -1, "weight": 2}
```

## Output formats

`text`:

```text
decay 0.900 · events 3
  channel  offset  w_pass  w_fail  raw p/f
  (all)    +0.910  1.810   0.900   2/1
  #write   +0.910  1.810   0.900   2/1
```

`value` prints just one channel's offset (default `(all)`), suitable for
scripts. `tsv` prints
`channel offset pass fail raw_pass raw_fail`. `json` includes the same fields
plus `decay` and `events`.

## Library

```python
import sys
sys.path.insert(0, "/path/to/Beytzah/math")
from decay import replay

state = replay([
    (["search", "content"], 1),   # pass
    (["search"], -1),             # fail
], decay=0.9)

print(state["channels"]["(all)"]["offset"])
print(state["channels"]["#search"]["offset"])
```

Generic channels keep their names; gymlab-style tags can be passed with or
without `#`.

## Used by gymlab

`gymlab` keeps the append-only TSV log and shows a decayed **Ability** offset
instead of a pass counter; `graph` shows decayed offsets and raw pass/fail
history per `#tag`. Override the gymlab decay with `GYMLAB_DECAY=0.95`.
