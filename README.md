# Beytzah · ביצה

**This is a public repo of software components between friends** — bits we
actually use ourselves and find genuinely useful. It exists so friends (and
anyone else who finds a piece useful) can grab it. Not polished product; the
parts we keep reaching for, kept in public instead of a drawer.

A shared **software LEGO box** — small, general-purpose, single-file components
that snap into any machine. Each piece is one script, does one job, documents
itself with `-h`, and composes with every other piece. Every piece in this repo
is a symlink to its own git repo under `~/Software/<name>/`; the real code,
docs, and history live there.

The name is Hebrew for *egg* — the box where we keep the good parts.

## Layout

- repo root — the core, shared pieces (the table below)
- `math/` — pure math/logic setups you can point any system at (`decay`; [`read`](math/read.md), the read framework for choosing between options with many tradeoffs: rank by weight, exchange into one unit, add, decide; recursive goals, and the flow formula for learning the weights from salience and ROI)
- `skills/` — agent skills ([`specripper`](skills/specripper/SKILL.md): informed-buy/compatibility agent with trait store, project ledger, recursive system probe and Playwright hunting; Cannon's `cut-and-reorder` and `burn-plugins`)
- `cannon/` — the Cannon content automator suite: video indexer, edit engine, editing harness, sync calibration, burn overlays + plugins. Setup for humans and agents: [`cannon.md`](cannon.md)
- `Ben/` — Ben's personal components
- `Damian/` — Damian's personal components

## Installing

Clone, then self-bootstrap (installs every piece onto your `PATH` as its
simple name — no extension):

```sh
git clone https://github.com/flowforge-development/Beytzah
cd Beytzah
../addcmd/addcmd.sh addcmd.sh status.sh nosleep.sh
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
| `scribe` | `scribe` | dark-mode UI for bulk human-in-the-loop work (tagging, verifying, rating): one JSON recipe lists the controls (buttons, sliders, text fields) and the items (text, images, audio, video, tables); answers are written back into the recipe. See [`scribe.md`](scribe.md) |
| `gymlab` | `gymlab` | pluggable arcade test harness: a lab is a bash file with tasks, hints, solutions, a test engine, and tag bags; `gymlab` supplies the ASCII banner, `cheat/hint/task/reset/solve/graph`, and decayed ability tracking. See [`gymlab.md`](gymlab.md) |
| `gym` | `gym` | tagged drill gyms: `gym regex`, `gym dabar`, named permanent drills with weighted/negated Dabar-style tag mixes, MCQ/written/lab question types (labs drop you in a workspace and verify), saved state/results by date/time, docs folder, legacy gymlab import, per-gym tutor agents. See [`gym.md`](gym.md) |
| `mkagent` | `mkagent` | standalone OpenCode agent maker with flexible prompt-kind schema (`mkagent-schema.json`: tutor, super-tutor, driver, researcher, worker, generic; dos/donts + suggested templates/vars + own inclusions; `--permission` V2 rules): `mkagent NAME --description ... --kind tutor --var ...` writes a valid frontmatter Markdown agent; `--list-kinds`, `--show-kind`, `--list`, `--show`, `--remove`. See [`mkagent.md`](mkagent.md) |
| `ask` | `ask` | lean Rust CLI to ask OpenCode agents: `ask [Agent] [LINES] <input...>`; remembers one active session per agent (30-day idle decay), `ask session` lists active sessions, `ask Robobrain 50 ...` includes the last 50 lines of piped stdin or the agent's prior ask transcript. Gym/gymlab intercept `ask` and route it to the gym tutor unless an agent is named. Repo: `~/Software/ask/`. See [`ask.md`](ask.md) |
| `decay` | `math/decay.py` | exponential decay accumulator / leaky integrator: replay an event log into per-channel pass/fail weights and a signed ability offset; old raw events stay recorded, larger balances decay harder, per-channel λ. Used by gymlab. See [`math/decay.md`](math/decay.md) |
| `reaper` | `reaper` | config-driven window rule log + open/close rules: plug any DE/system in with a `window_probe` command and per-rule `running`/`open`/`close` shell commands; log refreshes every 60 days (configurable). See [`reaper.md`](reaper.md) |
| `locksmith` | `locksmith` | config-driven encryption with runtime-unlocked keys: generate a key with configured key software (age/rage/…), store the secret as obfuscated XOR shares, seal/open files and append/read jsonl message vaults; crypto tool, keys and vaults all in config. See [`locksmith.md`](locksmith.md) |
| `query` | `query` | voice front door for an opencode agent: say "query", ask, say "query finished". Local wake word; transcription by OpenRouter's fastest provider (cloud won every comparison: see the read framework). The agent sizes every answer (simple / fog / lore), reads it aloud and shows a notification that never takes focus. "Look at my screen" attaches a screenshot and moves the session to DeepSeek, with a reminder every 30 min. Voice commands for sessions: "new session", "end session", "session status". Sessions are deleted when they end. See [`query.md`](query.md) |
| `fixpaths` | `fixpaths` | rewrite moved path prefixes across text files + symlinks: absolute (`/home/...`), home (`~/...`, `$HOME/...`, `${HOME}/...`, systemd `%h/...`), relative (`./...`, `../...`) and symlink targets; keeps style, dry-run default, `--write`, boundary-safe, skips VCS/binary/cache trees |
| `pwright` | `pwright` | Playwright browser mode for Ophanim: `search`, `page`, `hunt` — opens real search/product pages, returns links + JSON-LD offers/prices + page text + browser console log, never buys; also reachable as `ofan pw` |
| `specripper` | `skills/specripper/scripts/specripper` | informed-buy skill state: `~/specripper` home (movable), `traits.json` JSON list, canonical `projects.csv` ledger, per-project work folder + ratings/notes parser; see [`skills/specripper/SKILL.md`](skills/specripper/SKILL.md) |
| `specprobe` | `skills/specripper/scripts/specprobe` | recursive read-only home-system probe (CPU, memory, board/BIOS, GPU, storage, network, display, power, thermals, software/runtime), writes `home-system.json`/`.md` into a project work folder |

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
| `ofan` | `ofan` | dispatcher: `state` `target` `tap` `see` `win` `dom` `pw` `move` `at` `click` `down` `up` `drag` `key` `type` `pos` `wheel` `doctor` `selftest`; `--json` gives one envelope, exit codes are a taxonomy |
| `shot` | `shot` | screenshot with real client geometry: `--window PAT`, `--active`, `-w`, `--crop`, `--cursor`, `--json`; appends to a shot ledger |
| `wm` | `wm` | window control via KWin scripting: `list`, `geom`, `active`, `under` (topmost window under the pointer), `focus` (unminimize + activate); all take `--id UUID` |
| `cdp` | `cdp` | Chromium/Electron DevTools: `tabs`, `text`, `box CSS`, `hit X Y --expect SEL` (what is under a point), `eval`, `click CSS`, `fill`, `key CHORD`, `focus`, `scroll`, `shot`, `nav`; refuses to guess between multiple endpoints |
| `mouse` | `mouse` | closed-loop absolute move from real cursor position; `click [BTN] [at X Y] [--confirm CMD]` — **refuses to press unless CMD says the point is right**; `down`/`up`; `drag X1 Y1 X2 Y2`; `key CHORD` (OS-level); `type` |
| `wheel` | `wheel` | scroll notches via a short-lived uinput device (no daemon) |
| `cursorpos` | `cursorpos` | the real pointer position from KWin, one probe, `X Y` |
| `screen` | `screen` | monitor geometry for coordinate math |
| `doctor` | `doctor` | read-only check of every dependency; `body: ready` or a named failure |
| `selftest` | `selftest` | proves the body: 3 points ≤2 px, capture geometry match, window control; `--live` to run, dry by default |

Needs KDE Plasma 6 (KWin scripting), `ydotool`, `spectacle`, ImageMagick, `jq`,
and python3 with `websockets` for `cdp`.

**No portal, no consent prompts.** Absolute positioning is a uinput ABS jump
(`absput`) treated as a *coarse hint*, with the closed loop producing the exact
landing (`mouse at`). The compositor accelerates absolute jumps and shifts its
space per output; the loop absorbs both, so neither needs reverse-engineering.
The RemoteDesktop portal is exact but asks per session and will not remember a
bare binary, so nothing in the agent path uses it.

Every press is gated by an observation of the press point (I0). `ofan tap` is
the one action verb: it takes a handle (`win:PAT`, `dom:PORT#SEL`), aims,
observes that the handle is really under the pointer, presses, then observes
again and reports `changed:true|false|unknown`. It refuses instead of pressing
blind, and names what it found. Details: `fog.md`.

### The protocol

Every tool answers in one envelope, so nothing downstack has to guess a shape:

```
{"ok":true,"verb":"see","data":{...}}
{"ok":false,"verb":"see","error":"budget","msg":"..."}
```

`ofan` adds nothing on success — it forwards `--json` and passes the envelope
and exit code through unchanged. Exit codes are a taxonomy, not a boolean:
`0 ok · 1 usage · 2 precondition/contention/budget · 3 no match · 4 denied ·
5 failed`.

**Budget is the stop condition.** `shot` counts captures per session
(`OFAN_SHOT_CAP`, default 30) and refuses with `error:"budget"` when spent; the
reminder injects the same count, and `ofan state` reports
`shots/cap/remaining`. One counter, three readers. `--more` overrides once.

**Stacking matters.** `wm under` walks `workspace.stackingOrder` backwards
(topmost first); `windowList()` is creation order and will hand you the wrong
window. Clicks go to the topmost window under the pointer, which is not
necessarily the newest.

**No press without a pre-press observation.** A human moves, sees the button
under the cursor, then clicks. An agent that does both in one step has no moment
where that is true — so when it misses it has no evidence and starts theorising.
That is the spiral. Every press therefore takes a *gate*: a command that must
exit 0 first. `ofan press SEL` is the composed path — resolve the box, move,
ask the DOM what is under the pointer (`cdp hit`), press only on a match, and
name the culprit when it refuses.

    ofan press '#btn' --port 9333
    -> "mouse: refused: cdp: MISMATCH at 200,300: DIV#pad ''  (wanted #btn)"

**Keys: protocol before OS.** `ofan dom key ctrl+a` goes through CDP and cannot
miss its target. `ofan key` is OS-level and depends on the page holding DOM
focus — `Tab` can walk focus out into browser chrome, after which OS keys land
on the chrome, not the page.

**Playwright mode (`ofan pw`).** For research that needs a real browser without
touching the desktop, `ofan pw` dispatches to `pwright`: `search` returns result
links, `page` extracts title/JSON-LD offers/meta price/text/links + the browser
console log, `hunt` searches and visits top results and saves JSON/text/links/console
evidence. It is read-only and never buys. Use a subagent for Playwright work and
read the console log; see `pwright -h` and [`skills/specripper/SKILL.md`](skills/specripper/SKILL.md).

### Next

- **Effect verification** — `click at` proves the pointer was on target at press
  time, not that the UI changed. A before/after capture diff would close F02.
- **OCR / AT-SPI** — text for native apps, where CDP cannot reach. Pixels are
  still the only read path there.
- **Human-mouse layer** — recorded, deliberately unbuilt (`friction.md` F31).
  The dependency exists elsewhere; it is not MVP. When it lands: minimum-jerk
  path (Flash & Hogan 1985), Fitts's-law duration, log-normal dwell. Humanize
  the path, never the result — the closed loop still owns the landing.
- **Drag outside web apps** — `mouse drag` is proven against a text selection;
  window-title drags and file drops are unproven.

### The loop

```
screenshot -> controller event -> screenshot
```

Every action captures before and after, and returns **only a crop of what
changed inside the monitor under the pointer**, padded 30px:

```
{"ok":true,"verb":"click","data":{"button":"left","at":{"x":3076,"y":506},
 "monitor":"HDMI-A-1","box":"431x259+1680+0","diff":"…-diff.png"}}
```

Whole monitor changed -> whole monitor shows (a raised window is most of the
frame). `data.diff` is null when nothing changed. Frames ring at 400;
`ofan forget [KEEP]` deletes history (default: all). There is no `changed`
field - the image is the evidence.

## Cannon — the content automator

Raw footage in → indexed, edited, synced, burned video out. Lives in `cannon/`
(symlinked to the sibling `../Cannon` checkout). Full setup for humans and
agents: [`cannon.md`](cannon.md).

| component | entry point | what it does |
|---|---|---|
| 01 Ingestor / indexer | `cannon/index_video_for_agent.py` | Raw video → CFR master + frame-exact `edit_map.json` (words, utterances, speech/silence/noise). |
| 02 Edit engine | `cannon/cannon_edit.py` | Transcript/word lookup, dead-air recipes, frame-exact state + render. |
| 03 Editing harness | `cannon/cannon_harness.py` | Per-video workspace: clips, labels, tags, notes, cut/move, labeling, scratchpad, recipe export. |
| 04 Sync calibration | `cannon/cannon_sync.py` | SyncNet A/V offset analysis and corrected master/edit-map output. |
| 05 Burn overlays | `cannon/cannon_burn.py` + `cannon/burn_plugins/` | Timed HTML overlays over video; plugins `scripture_box`, `supporting_verses`, `original_language`. |

The editor agent and skills are exposed at
[`agents/cannon-editor.md`](agents/cannon-editor.md),
[`skills/cut-and-reorder`](skills/cut-and-reorder) and
[`skills/burn-plugins`](skills/burn-plugins).

## Agent rules

Operating contract for agents driving this machine: `AGENTS.md`. Short version:
click the visible target (keys are for text), never invent media unless asked,
no process management, no portal, verify before pressing.

## House rules

- **One file, one job.** If a piece starts doing two jobs, split it.
- **`-h` is mandatory.** Every piece prints its own help and exits 0.
- **No secret keys, no daemons, no install wizards.** Stock POSIX tools only
  (the sqlite probe uses python3 and says so).
- **Probe, don't assume** — auto-detect input shapes (same spirit as `status.sh`).
- `set -u` everywhere; exit codes mean something (so pieces compose in scripts).

PRs welcome for new pieces — bring a `-h` and a one-line addition to this table.
