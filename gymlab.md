# gymlab — make your own gym

`gymlab` is a pluggable arcade test harness. A **lab** is just a bash file
with a few functions and arrays; `gymlab` supplies the banner, commands,
state, logs, and tag graph.

```sh
gymlab LAB_FILE
```

It opens with an arcade ASCII banner spelling `LAB_NAME`, then runs random
tasks from `LAB_TASKS`. Every lab automatically gets:

```
cheat · hint · task · reset · solve · graph · help · quit
```

Labs may add custom commands too.

---

## Minimal lab

Save as `hello-lab/lab.sh`:

```bash
LAB_ID="hello-lab"
LAB_NAME="HELLO LAB"
LAB_TAGLINE="Say the word."
LAB_CHEAT="$LAB_DIR/CHEATSHEET.md"
LAB_TASKS=(hello)
LAB_CUSTOM_COMMANDS=()

task_hello_setup() {
    TAGS=(greeting easy)
}

task_hello_prompt() {
    echo "Type the word hello."
}

task_hello_hint() {
    echo "It starts with h."
}

task_hello_solution() {
    echo "hello"
}

lab_handle_input() {
    if [ "$1" = "hello" ]; then
        CHECK_MSG=""
        return 0
    fi
    CHECK_MSG="not hello"
    return 1
}

lab_selftest() {
    task_hello_setup
    lab_handle_input "hello"
}
```

Run it:

```sh
gymlab ~/hello-lab/lab.sh
```

Test it:

```sh
gymlab ~/hello-lab/lab.sh --selftest
```

---

## Lab interface

### Required globals

| name | what |
|---|---|
| `LAB_ID` | slug used for state file (`A-Za-z0-9._-`) |
| `LAB_NAME` | title rendered as the ASCII arcade banner |
| `LAB_TASKS` | bash array of task ids |

`LAB_NAME` supports `A-Z`, `0-9`, space, `-`, `_`; lowercase is uppercased.

### Optional globals

| name | what |
|---|---|
| `LAB_TAGLINE` | one line under the banner |
| `LAB_PROMPT` | prompt string (default `>`) |
| `LAB_CHEAT` | path to cheat sheet (default `$LAB_DIR/CHEATSHEET.md`) |
| `LAB_CUSTOM_COMMANDS` | array of extra command names |

`LAB_DIR` is set by `gymlab` to the lab file's directory. `GYMLAB_STATE`
overrides the state directory (default `~/.local/state/gymlab`).

### Task hooks

For each id in `LAB_TASKS`:

| hook | required | what |
|---|---|---|
| `task_<id>_setup` | yes | build fixtures, set `TAGS=(...)`, optionally set `T_PROMPT` / `T_HINT` / `T_SOLUTION` |
| `task_<id>_prompt` | no* | print the task prompt |
| `task_<id>_hint` | no* | print a hint |
| `task_<id>_solution` | no* | print the solution for `solve` |

\* A task may set `T_PROMPT`, `T_HINT`, `T_SOLUTION` as variables in its setup
instead of defining the three functions. Use whichever is cleaner.

### Input + test engine

```bash
lab_handle_input() {
    local line=$1
    # return 0 = passed, nonzero = failed
    # set CHECK_MSG on failure
}
```

`gymlab` passes every non-command input to `lab_handle_input`. Return `0` to
pass the task (it logs a pass and moves on), or nonzero to fail (logs a fail
and prints `CHECK_MSG`). If a lab does not define `lab_handle_input`,
`gymlab` falls back to `task_<id>_check` for each task.

### Optional hooks

| hook | what |
|---|---|
| `lab_prepare` | runs before every task setup and on `reset` (e.g. reset a sandbox dir) |
| `lab_init` | runs once before the first task |
| `lab_task_name ID` | display name for a task (otherwise the id or `TASK_NAME`) |
| `lab_task_tags ID` | fallback tags if setup did not set `TAGS` |
| `lab_selftest` | the lab's own `--selftest`; exit 0 on success |
| `lab_cmd_<name> [args]` | implementation for each name in `LAB_CUSTOM_COMMANDS` |

Custom commands are checked after built-ins and before `lab_handle_input`.
Names may not collide with built-ins (`cheat hint task reset solve graph
stats help quit q exit`). `args` is everything after the first word.

---

## Commands supplied by gymlab

| command | behavior |
|---|---|
| `cheat` | print `LAB_CHEAT` |
| `hint` | run the current task's hint |
| `task` | reprint the current task |
| `reset` | run `lab_prepare` + the current task's setup again |
| `solve` | print the solution and move on; **not** counted as passed |
| `graph` / `stats` | decayed ability offset by `#tag`, with raw pass/fail history |
| `help` | built-in + custom command list |
| `quit` | leave |

No ranks, points, or streaks. The score is an **ability offset** computed by
`math/decay.py` (a leaky integrator / exponential decay accumulator) from the
append-only pass/fail log — not a raw pass counter. Old events stay in the log;
the displayed offset decays as new events arrive. Set `GYMLAB_DECAY` (default
`0.9`) to change the per-event decay factor.

---

## Tags and graph reads

Give each task a tag bag in setup:

```bash
task_foo_setup() {
    TAGS=(write op replace)
}
```

Each attempt appends one TSV row to:

```
$GYMLAB_STATE/<LAB_ID>.tsv
```

Columns: `timestamp`, `task`, `pass|fail`, `tag1,tag2,...`.

`graph` replays that log through `decay` and prints the decayed ability
offset per channel, with the decayed weights and raw pass/fail counts:

```
decay 0.900 · events 11
  channel  offset  w_pass  w_fail  raw p/f
  (all)    +1.234  3.456   2.222   8/3
  #write   +2.100  2.100   0.000   5/0
  #op      +0.910  1.810   0.900   3/1
```

`offset` can be positive or negative; old mass is multiplied down each event
(a larger balance loses more in absolute terms), per channel. The log itself
is never rewritten.

Offline: `gymlab LAB_FILE --graph` or `decay --gymlab <log.tsv>`. The TSV is
plain text for any external graph reader; see `math/decay.md`.

---

## CLI

```sh
gymlab LAB_FILE                 # run the dojo
gymlab LAB_FILE --selftest      # lab_selftest
gymlab LAB_FILE --list          # list task ids/names
gymlab LAB_FILE --cheat         # print cheat sheet
gymlab LAB_FILE --graph         # tag graph
gymlab LAB_FILE --help          # lab controls
gymlab --help                   # harness help
```

`GYMLAB_TASK=id gymlab LAB_FILE` forces one task.

---

## Put a lab on PATH

Wrap it:

```bash
#!/usr/bin/env bash
exec gymlab "$HOME/hello-lab/lab.sh" "$@"
```

Install the harness and wrapper with Beytzah's `addcmd`:

```sh
addcmd gymlab hello-lab
```

Then `hello-lab`, `hello-lab --selftest`, `hello-lab --graph`, etc. work from
anywhere.

---

## Reference labs

- `~/d-gym/lab.sh` — Dabar gym, 26 tasks, sandboxed command testing, custom
  `ls` / `cat` commands.
- `~/regex-gym/lab.sh` — regex gym, 16 tasks, variable-style
  `T_PROMPT`/`T_HINT`/`T_SOLUTION`, custom `lines` command.
