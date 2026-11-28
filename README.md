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

## House rules

- **One file, one job.** If a piece starts doing two jobs, split it.
- **`-h` is mandatory.** Every piece prints its own help and exits 0.
- **No secret keys, no daemons, no install wizards.** Stock POSIX tools only
  (the sqlite probe uses python3 and says so).
- **Probe, don't assume** — auto-detect input shapes (same spirit as `status.sh`).
- `set -u` everywhere; exit codes mean something (so pieces compose in scripts).

PRs welcome for new pieces — bring a `-h` and a one-line addition to this table.
