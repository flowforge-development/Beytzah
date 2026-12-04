# fog.md — Ophanim: what is lit, what is dark, and what one fix would delete

Not a backlog. Each entry is a *mechanism*: adopt it and a whole class of
failures stops being possible, rather than one symptom disappearing.

Status: `lit` (probed on this machine) · `dark` (assumed) · `fog` (a class, fix
is structural)

---

## Why every input tool you have seen is weird or buggy

They all share one shape: **invert a nonlinear pointer-acceleration transform
they never measured, open loop, at low sample rate.** xdotool, ydotool, dotool,
pyautogui, robotjs, every vision agent. The compositor owns the transform; the
tool guesses it from a delta it chose. That is inverse kinematics with no plant
model and no feedback. At 1 px off it is "fine"; at 30 px it is "buggy".

Ours is closed-loop, which is why it lands within 2 px — and it still feels
mechanical, because it is iterating against a ~150 ms oracle with a 2 px
deadband. The controller is a workaround for the real problem, not the solution.

Three escapes, one exit:

1. **Don't invert it** — position absolutely, compositor-side (Tier 1).
2. **Measure it** — gain as a function of velocity, feedforward (Tier 3).
3. **Bypass it** — our own surface inside the compositor (Tier 5).

---

## Tier 0 — invariants

Policy enforced in the envelope, not features. No dependencies. Highest
convergence per line in the repo.

### I0 — no press without a pre-press observation of the press point  · lit, built

The real gap between a human and an agent is not eyes, it is **checking that the
action will hit what you intend, before you take it.** A human moves, sees the
button under the cursor, then clicks. An agent that moves and clicks in one step
has no moment where that is true — so when it misses, it has no evidence, and
starts theorising. That theorising is the spiral.

Fixes, in order of cheapness:

1. **DOM hit-test** — `cdp hit X Y --expect SEL` asks the page what is under the
   pointer and whether it matches. Exact, free, no pixels. This is live visual
   feedback with the vision taken out.
2. **Window capture** — crop a region around the pointer and hash it.
3. **OCR** — only for native apps where 1 and 2 cannot reach.

Mechanism: every press takes a **gate** — a command that must exit 0 or the press
does not happen. `mouse click ... --confirm CMD` refuses with exit 3 and prints
what it actually found. `ofan press SEL` is the composed path: resolve box, lift
to global, move, hit-test, press only on a match.

Deletes: F02 and the entire "why did it fail" spiral. Verified live:

    ofan press '#btn'          -> clicked 1 -> clicked 2
    click at 522 320 --confirm false
      -> {"ok":false,"error":"no_match","msg":"mouse: refused: confirm command failed"}
    ... --confirm 'cdp hit 200 300 --expect #btn'
      -> MISMATCH at 200,300: DIV#pad ''  (wanted #btn)  rc=3

The refusal names the culprit. That is the difference between a bad action and a
bad theory.

### I1 — `ok` implies observed  · lit, built
Every mutation returns evidence, or `unverified:true` and a loud warning. There
is no third option.
Deletes: the silent-lie class. F02, F29, F35, F39, F42, F44 were all one
consumer claiming success it had not checked.

### I2 — geometry travels with the observation
Every pixel-bearing result carries `{x,y,w,h,origin,scale}`, and no downstream
consumer derives any of it.
Deletes: F04, F05, F16, F18, F19, F43. This class has already recurred four
times in three sessions; it is structural.

### I3 — one target namespace  · lit, built
`{kind:"win"|"dom"|"ocr", id, box, text, source}`. Every action takes a handle;
nothing takes a regex and hopes.
Deletes: F06, F07, F08, F14, F20, F21, F24, plus the whole "no matching window"
family. Nine friction entries, one shape.

Built as handles, not a struct: `win:PAT`, `win:{uuid}`, `dom:PORT#SEL`.
`ofan target [PAT]` lists them; `ofan tap HANDLE` is the only action verb and
takes either kind. `press` is deleted - it was the same action for one kind
only, which is exactly the guessing this removes.

### I4 — an action is attempt + observation  · lit, built
`click`/`drag`/`type` return `changed:true|false|unknown` from a window-geometry
hash or DOM diff, not from "the command exit 0'd".
Deletes: F02. Turns "did it work" into a fact. Costs one observation per action,
which is why I5 exists.

### I5 — budget is the stop condition  · lit, done
### I6 — a help flag never acts  · lit, done
### I7 — one counter, many readers  · lit, done

---

## Tier 1 verdict — probed 2026-12-04, three paths, none free

| path | result | blocker |
|---|---|---|
| **RemoteDesktop portal + libei** | **exact 1:1 absolute** (`800,400` -> `800,400`); buttons, scroll, chords all work; one libei client per EIS fd, so a daemon must hold the session | consent **per session**; no `restore_token` is issued for a bare host binary (empty app_id), so KDE cannot remember. One prompt per boot at best, per move in the worst case |
| **uinput ABS + BTN_LEFT** | accepted and moves, but **accelerated**: landing depends on the jump vector (changing y by 40 changed x by 100). Not absolute | it is the same plant problem as relative, wearing an absolute API |
| **uinput ABS + stylus class** | unaccelerated, but **not 1:1**: ask `2100` lands `1749`, and the y axis is inert. It is mapped to one output with its own scale | needs reverse-engineering KWin's tablet->output mapping for a gain of nothing over relative |
| **KWin scripting** | `workspace.cursorPos` is **read-only** (`Cannot assign to read-only property`) | absolute input cannot come from KWin scripting; only a C++ effect plugin (Tier 5) |

Conclusion: there is no lowest-layer absolute position for free on this stack.
The portal is exact but gated; uinput absolute is either accelerated or
mis-mapped. **The relative closed loop stays**, and the pre-press gate (I0) is
what actually raised output quality — a miss becomes a named refusal instead of
a theory. Revisit only if a task needs pixel-exact placement where the gate
cannot reach (native apps with no DOM and no window capture).

## Resolved: the prompt is deleted, not negotiated  · lit, built

The portal asks per session and will not issue a restore token to a bare binary
(empty app_id). Two ways out of that: fight the broker (seed KDE's permission
store / forge an app_id) or stop using the broker. Fighting it is coupling to
one KDE version's internals for a capability we do not need.

**Absolute positioning without the portal:**

    absput X Y     one uinput ABS jump          (coarse hint, 150ms pickup)
    mouse at X Y   absput, then closed-loop slam (exact, ~500ms)

The compositor accelerates the jump and shifts its absolute space per output.
That no longer matters: the jump only has to land *near*, and the closed loop
produces the truth. Measured sweep, no portal, no prompt:

    at 200,500   -> 200,500      at 1800,500  -> 1800,500
    at 3500,1000 -> 3499,1000    at 3599,1079 -> 3599,1079

Why this beats reverse-engineering the acceleration curve: the curve buys one
iteration, and it is version-dependent. The loop is exact for any curve. Why it
beats token harvesting: no app_id, no permission store, no broker. **Nothing in
the agent path speaks the portal at all**, so the prompt cannot appear.

Cost: ~500ms per absolute move (0.5s of which is device pickup). The relative
`move` remains for when that matters.

## Tier 1 — replace the plant (the one-swoop)

**Probed on this machine, just now:**

- KWin scripting `workspace.cursorPos` is **read-only** — `TypeError: Cannot
  assign to read-only property`; absolute positioning cannot come from KWin
  scripting, only from a C++ plugin (Tier 5) or the portal (Tier 1)

- `org.freedesktop.portal.RemoteDesktop` exposes
  `NotifyPointerMotionAbsolute`, `NotifyPointerButton`,
  `NotifyPointerAxis`, `NotifyPointerAxisDiscrete`, `NotifyKeyboardKeysym`,
  `NotifyKeyboardKeycode`, `NotifyTouchDown/Motion/Up`
- `AvailableDeviceTypes = 7` (keyboard | pointer | touch)
- xdg-desktop-portal 1.20.3, xdg-desktop-portal-kde 6.3.5, libeis 1.3.901
  installed; `libei-dev` is a candidate at the same version, not installed

What it deletes, permanently:

- uinput device, `/dev/uinput`, the `input` group dependency
- ydotool and ydotoold — an entire daemon class
- relative motion, the acceleration inversion, the gain estimator, `MAXSTEP`,
  `TOL`, contention detection, edge-clamp detection
- fork-per-step latency (47 ms / 20 steps)
- scan codes and the hand-written key table — keysyms instead
- "clicked a different window because the pointer moved" — the compositor sets
  the position, so there is nothing to drift
- the motion half of F11, F12, F13, F22, F23, F29, F31, F36, F38, F41, F42

Cost: one client (~200 lines C against libei, or Python if we bind it), one
consent dialog at `Start`, and a persisted `restore_token` so consent is once
per machine. Risk: consent UI behaviour, token staleness, portal-kde quirks —
so probe with a throwaway client that moves to one known point and read back
before rewriting `mouse`.

What it does **not** solve: window identity (keep `wm`), perception (keep `cdp`
and eventually AT-SPI), effect verification (still I4).

Bonus that changes the roadmap: with absolute positions, human-mouse stops
being a control problem. It is just a list of absolute points. F31 becomes
cheap instead of hard.

---

## Tier 2 — continuous observation (ScreenCast)

ScreenCast portal + PipeWire gives a frame stream instead of one capture per
observation. Deletes: capture latency, the need for a tight shot budget, the
"stale window" class.
Cost: a second consent, a PipeWire consumer, frame hashing to avoid reprocessing
identical frames.
Only worth it when observation rate is the bottleneck. It is not yet — budget
already bounds it.

---

## Tier 3 — measured plant (fallback if Tier 1 is refused)

Calibration as data, not code: send a ramp of known deltas at five speeds, fit
`gain(velocity)` as a function, store it per session, then execute one-shot
feedforward moves with a single verification.
Deletes: F12/F29 thrash and the 2 px deadband hack.
Cost: ~2 s at session start, no new dependencies.
This is the honest fallback if the portal path is unavailable.

---

## Tier 4 — recipes as data

One file per app: entry points, scroll strategy, "prefer dom over see",
selectors, known geometry. One loader, N configs.
Deletes: rediscovering Stoat every session (30 screenshots), F06, F24, and the
per-app token bleed. Zero dependencies. This is "specificity is a general
component with a specific config", already believed and never built.

---

## Tier 5 — make our own

A KWin effect plugin exposing one D-Bus object: `observe`, `act`, `key`,
`targets`. The only way to get absolute input **and** window identity **and**
capture in one call without portal consent.

Cost: C++/Qt, ~300–500 lines, per-KWin-version, needs root to install.
This is not a rewrite of the harness; it is deleting the harness's input
half and letting the compositor own it.

**Trigger, numeric, so we do not drift into it by frustration:**

- Tier 1 is rejected or libei gaps appear, **and** any of:
- more than 1 in 20 moves still needs >3 corrections after Tier 3, or
- input code exceeds ~400 lines across more than 3 files, or
- a new input surface (touch, tablet, multi-pointer) is needed

Then stop patching and write the plugin.

---

## Harness rule learned the hard way

**Normalize only the shapes you can measure.** The dispatcher was right to stop
parsing verb output (one envelope, tools own their shape). It was wrong to
normalize *geometry*: every attempt to derive an origin, a scale, or a mapping
produced a silent lie (F29, F35, F42, F43, and four more). Absolute coordinates,
origins, and regions are either measured with an oracle or asked for with an
API — never computed from a format. Pointer-relative shapes are safe to
normalize; absolute geometry is not.

## Not converging

- **OCR for native apps** — a dependency for a problem we do not have until
  CDP-less apps actually matter. AT-SPI is the cheaper read path there.
- **Persistent watcher** — the HUD only.
- **Human-mouse** — recorded with the math, deliberately unbuilt (F31).
- **A second language or runtime** — the instability has never been language.
  It has been unverified shapes.

---

## Order, if he says go

1. **Tier 1 probe** — minimal libei client, absolute move to one known point,
   read back with `cursorpos`. Exact = delete the controller. Needs one sudo for
   `libei-dev` (the lease is currently expired).
2. **I1 + I4** in the envelope — no dependencies, deletes the loudest class.
3. **I3** target namespace — nine entries, one shape.
4. **Tier 4** recipes.
5. **Tier 3** only if Tier 1 loses.
