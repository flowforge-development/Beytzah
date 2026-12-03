# friction.md — Ophanim (Beytzah harness)

Every place the agent (or the human) lost time, guessed, retried, or lied to
itself while driving the desktop. Append-only: mark `fixed`, never delete.
Each entry: what happened → cause → fix.

Status: `open` · `partial` · `fixed`

---

## Agent policy

### F01 — No stop condition (reported by Damian)
Read 30+ screens of Saved Notes; kept paging until the human typed "thats enough".
Cause: no notion of "the question is answerable now" or a screen/token budget.
Fix: `reminder.ts` — opencode plugin that appends the reminder to the system
prompt on the first model call of every session and every 5th call after.
Trace: `~/.local/state/beytzah/reminder.log`. Text is verbatim (below).
Status: fixed (loaded; injection verified in trace)

### F02 — Actions were never verified
Claimed "click landed" when the click had done nothing (twice). Cause: no
read-back after input; trusted `mouse pos` which was itself fabricated.
Fix: every mutating action gets a verify step (window list / cursor pos / UI
diff). Clicks: capture before+after, compare. Moves: `cursorpos`.
Status: partial (moves now verified; clicks not)

### F03 — No budget accounting
Full-screen shots are 3600×1080 and cost ~1.5k tokens each; the crawl burned
context on overlap. Cause: no cost model in the loop.
Fix: default to window-region captures; cap pixels; count screenshots in a
ledger and stop at N unless asked.
Status: partial (shot appends to shots.log; nothing enforces a cap yet)

### F04 — Eyeballed coordinates from a downscaled image
Displayed image is 2000px wide for a 3600px capture (×1.8); first click used
guessed coordinates and missed.
Fix: never derive coords from rendered image; use `screen` + window geometry +
element-relative offsets. Print geometry with every capture.
Status: open

### F05 — Two coordinate spaces
Screenshot bounding box is 3600×1080 at (0,0), but the left monitor starts at
y=30 (`DVI-D-1 0 30`). Pixels ≠ layout coords for one output.
Fix: `shot` prints origin + size and maps; `screen` already prints geometry.
Status: fixed (shot --window/--active/--crop print origin; verified 1680,24)

### F06 — App-level flow unknown
Did not use Stoat's message search; had to discover Saved Notes by hand; no
idea PageUp works but wheel doesn't.
Fix: per-app cheat sheets (`%h/cheats/stoat.md`): entry points, scroll keys,
search box, what is hidden behind hover.
Status: open

---

## Window management

### F07 — No way to list windows
Started by screenshotting and zooming into the taskbar to find Stoat.
Fix: `wm list` (caption, class, geometry, desktop, minimized) via KWin script.
Status: fixed (`wm list`, 15 windows, verified)

### F08 — Window existed but was not on screen
Stoat was running (Flatpak) with a live window; re-running `flatpak run` did
not raise it. Only KWin scripting found and activated it.
Fix: `wm focus <pattern>` / `wm raise`. Never relaunch to "find" a window.
Status: fixed (`wm focus` unminimizes + activates; used to raise Stoat)

### F09 — KWin access was ad hoc
Wrote throwaway scripts to `/tmp/opencode/*.js`, loaded through
`org.kde.kwin.Scripting`, parsed `journalctl` per call (~0.5 s), and hit stale
lines until probes got unique tokens.
Fix: one persistent KWin script + `wm`/`cursorpos` wrappers; stable plugin
names; token per probe (done in `cursorpos`). Long-term: D-Bus push channel.
Status: partial (unique script per call avoids cache races; still one script per call, no persistent watcher)

### F10 — Tooling drift
`qdbus` (Qt5) is absent; only `qdbus6` exists. Scripts must not assume `qdbus`.
Status: fixed (wrappers call `qdbus6`)

---

## Coordinates & pointer

### F11 — `ydotool mousemove -a` is silently broken here
Absolute moves land at (1,31) regardless of target (500,500 and 65535,65535
both clamp to the top-left). No error, exit 0.
Cause: abs axis mapping under KWin/libinput does not match the layout.
Fix: never use `-a`; compute deltas from real position and send relative.
Status: fixed (`mouse move` = closed loop)

### F12 — Pointer acceleration is not flat
Relative 500 px → 945 px; 1000 → 1320; 300 → 300 (speed-dependent). The
`XLbInptAccelProfileFlat` write did not reliably stick.
Fix: measure gain per axis from the first move, scale corrections; converge
with feedback rather than assuming 1:1.
Status: fixed (controller in `mouse`)

### F13 — Click button codes were wrong
Used 0x00/0x01/0x02 (KEY_RESERVED) — `ydotool click` accepted them, exit 0,
and did nothing. Two "clicks" were no-ops before this was caught.
Fix: 0xC0 left / 0xC1 right / 0xC2 middle. Harness should validate codes and
verify effect.
Status: fixed

### F14 — First click only focuses
After raising a window, the first click activates it; the intended control
needs a second click.
Fix: `wm focus` before clicking, or click-verify-retry once.
Status: partial (`wm focus` first; no automatic click-verify-retry)

### F15 — Tracked position was fiction
`mouse move` recorded the *target* in `~/.local/state/beytzah/cursor` even
when the move failed; `mouse pos` printed it as truth.
Fix: state = verified real position only; otherwise print `unknown`.
Status: fixed

### F16 — Agent cannot see its own pointer
Spectacle omits the cursor; position had to be inferred.
Fix: optional crosshair overlay at the tracked point in captures, and the
cursor HUD. `cursorpos` gives truth; draw it on the shot.
Status: partial (shot --cursor exists; pointer-burn not yet verified)

---

## Perception

### F17 — Full-screen captures, then crop + upscale
Every inspection cost a 3600×1080 read plus a derived crop (panel.png ×4).
Fix: capture the target window only (`spectacle -a`/`-w`) and crop by geometry
before reading; never upscale what can be read at 1×.
Status: fixed (`shot --window` gives exact client pixels, no crop/upscale)

### F18 — Active-window capture can be the wrong window
`spectacle -a` captures whatever is active; after input tests it re-captured
the same stale frame (identical md5 three times).
Fix: `shot --window <pattern>` resolved through `wm`, not "active".
Status: fixed (`shot --window` resolves via wm and focuses, then captures)

### F19 — Shadow padding shifts the mapping
`spectacle -a` output is 1312×762 for a 1280×720 client — ~16 px of shadow on
each side. Element coords from the PNG are offset from global coords.
Fix: ask KWin for client geometry; subtract the border (or crop it) before
computing click points.
Status: fixed (client geometry + `-S -e`; size_mismatch=0 verified)

### F20 — No text extraction
Everything was read by vision: slow, token-heavy, and typos entered the loop.
Fix: optional OCR (`tesseract`) or AT-SPI tree read for Electron/GTK apps;
return text + boxes, click by box.
Status: partial (`cdp text` for Chromium/Electron; native apps still pixels)

### F21 — Duplicate content across captures
Consecutive PageUp screens overlapped; the same note was read twice.
Fix: OCR/transcript with append-only dedupe, or diff consecutive frames and
read only the new band.
Status: partial (cdp text replaces frames for web apps; no dedupe between reads)

---

## Input semantics

### F22 — Wheel did nothing; PageUp worked
`ydotool mousemove -w -y -5` produced a hover overlay but no scroll in Stoat;
PageUp scrolled only after clicking the message pane to focus it.
Fix: `scroll` helper: focus pane → key PageUp/PageDown → verify by frame diff;
fall back to wheel.
Status: partial (`wheel` creates a uinput device, verified; scroll not yet observed in an app)

### F23 — No press/hold or drag
`ydotool click` is a full press+release; cannot drag a scrollbar thumb.
Fix: `mouse down|up` using raw key events (`ydotool key` with BTN codes), or
avoid drags entirely.
Status: open

---

## App data

### F24 — Local store unreadable
Stoat's message DB (LevelDB under the Flatpak user-data dir, 57 MB) is
compressed; `grep` for known note text found nothing.
Fix: either attach to Electron via `--remote-debugging-port` and read the DOM,
or accept screenshots. CDP is the robust path for text-heavy apps.
Status: partial (cdp is the path; attach to Stoat unverified, app was closed)

---

## Harness maintenance

### F25 — Throwaway scripts, no regression tests
The working tools (`cursorpos`, `mouse`, KWin probes) were written mid-task
into the repo and `/tmp`; nothing proves they still work tomorrow.
Fix: `beytzah selftest`: move pointer to 3 known points and verify ≤2 px;
click a test window; capture and checksum. Run on demand.
Status: fixed (`ofan selftest --live`: 3 points <=2px, capture, window control)

### F26 — Friction was reconstructed from memory
This file was written after the fact; details were lost.
Fix: agent appends an entry the moment a step needs a second attempt. One
line is enough.
Status: open

### F27 — Plugin logging is silent
`console.log` from a server plugin does not reach `opencode.log`, so "did the
hook run?" was unanswerable from the logs.
Fix: plugins trace to a file under `~/.local/state/beytzah/` (the reminder
plugin appends session + call number). `opencode plugin list` confirms load;
the trace confirms execution.
Status: fixed (reminder.log)

---

## Reminder injection (fix for F01)

Goal: the agent gets a short operating reminder without a human interrupt —
frequently, not only at compaction.

Trigger: first model call of each session, then every 5th call. Override with
`BEYTZAH_REMINDER_EVERY`.

Payload (verbatim, Damian):

> Don't get distracted. Stop and think if what you are doing is really fixing
> a bottleneck for the official task. Even if it is, when will you stop? And
> is there a better way? What could you do that would solve every problem in
> one swoop? Remember your prompt.

Mechanism: `reminder.ts` (copy in this repo, installed at
`~/.config/opencode/plugins/beytzah-reminder.ts`). It registers
`ctx.session.hook("context")`, counts calls per session, and appends
`[operating reminder] …` to `event.system` when due. Ephemeral: it affects the
outgoing request only, never persisted history.

Why not `session.instructions.entry`: a durable entry is always present and
becomes wallpaper. Periodic injection refreshes attention and then disappears.

---

## Fixed in this session

- `reminder.ts` — periodic operating reminder injected via
  `ctx.session.hook("context")`; verified in `~/.local/state/beytzah/reminder.log`.
- `cursorpos` — real pointer position via KWin (`workspace.cursorPos`), unique
  probe token, ≤1 px readback.
- `mouse move` — relative uinput deltas + measured-gain correction; verified
  target within 1 px in ~0.5 s.
- `mouse click` — 0xC0/0xC1/0xC2.
- Flat acceleration attempted via `kcminputrc` (`XLbInptAccelProfileFlat`);
  not trusted — the controller works without it.

---

## F28–F30 — mould found in the fix itself

### F28 — Self-inflicted: gain inverted in the rewritten pointer loop
Rewrote `slam` to step-limit (correct reason: a single 1878 px jump cannot
measure gain under nonlinear acceleration). In the rewrite I stored gain as
"command per actual" but still *divided* by it, so every overshoot amplified the
next step. Pointer ran to a screen corner and stayed.
Cause: no property test on the controller; only "does it land" after the fact.
Fix: gain is now actual/commanded, clamped 0.3–4.0x, and a sample whose
direction contradicts the command is discarded as contamination (2 strikes =
exit 2, "pointer moved by something else") instead of fighting a human.
Status: fixed (`mouse move 2160,270` -> 2158,272; 0.47 s near move)

### F29 — `shot --active` printed origin 0,0 for a window at 1680,24
The capture was correct; the metadata lied. Any click built from it would be
1720 px off. Found because `selftest` cross-checked capture size against window
geometry instead of trusting the number it was given.
Cause: only `--window` resolved geometry; `--active` hardcoded the origin.
Fix: `wm active` (workspace.activeWindow) and `--active` now reports real
origin; verified 1920x1009 @ 1680,24, mismatch=0.
Status: fixed

### F30 — `cdp` would silently attach to the wrong browser
Three DevTools endpoints were listening (9222/9223/9225, leftovers from
testing). `find_port` returned the first and drove tab 0.
Cause: "first endpoint wins" is a guess dressed as discovery.
Fix: one endpoint = use it; several = refuse and list them, require `--port`.
Status: fixed

## Named

The body is **Ophanim**, entrypoint `ofan`. Why: Ezekiel 1 describes wheels
inside wheels whose rims are full of eyes (sight), that go straight forward and
turn not (heading), and Daniel 7:9 puts fire in the wheels. The first
machine-vision description in scripture, and the Ophanim are the vehicle, not
the messenger — a harness is a vehicle.

## Verified end to end (this session)

`ofan doctor` 7/7 pass, CDP ambiguity correctly warned.
`ofan selftest --live` -> 3 points within 2 px in 4.4 s, capture 1920x1009 @
1680,24 with matching geometry, 15 windows under control, cursor restored.
`cdp` text/click/fill/scroll/shot exercised against a live page (click changed
button text, fill set value, scroll hit document end).
`wheel` creates and destroys its uinput device cleanly; scroll not yet observed
in a real app.

### F31 — Clicks are obviously synthetic (Damian)
Every click is a teleport followed by a one-frame press. No approach path, no
dwell, no timing variance. A behavioral detector separates that from a human
trivially, which makes automated and manual sessions behave differently on the
same machine.

Fix: a human-mouse layer under `ofan move/click`.
- path: minimum-jerk trajectory (Flash & Hogan 1985) — human reaching is a
  smooth bell-shaped velocity profile, not a straight line at constant speed
- duration: Fitts's law, `T = a + b·log2(D/W + 1)`, so far targets take longer
- error: fast moves overshoot and correct once, like a real hand
- press: log-normal dwell before button-down, release timing jitter
- noise: small per-user tremor, and never the same path twice

Known prior art worth reading before building: `ghost-cursor` (JS) and its
Python port implement Fitts + Bezier; `windmouse` is the simpler classical
algorithm. Replaying a recorded human dataset is the cheap version; generating
from the model is the general one.

Constraint: this sits under the controller, not inside it. The closed loop must
still land within 2 px — humanize the *path*, never the *result*.
Status: open (requirement recorded)

---

## Convergence pass (the interface was the friction)

### F32 — Every tool failed differently; none of it machine-readable
`wm` exited 1 for no-match, `mouse` exited 1 for bad input *and* for failed
convergence, `cdp` exited 1 for everything. A caller could not distinguish "no
such window" from "permission denied" without string-matching prose. I called
this cosmetic when it was proposed. It was not: the consumer is not this one
session, it is every fresh context that has to rediscover the shapes.
Fix: `ofan` owns the schema, tools keep their jobs.
- `--json` emits exactly one envelope on stdout:
  `{ok:true,verb,data}` or `{ok:false,verb,error,msg}`
- fixed exit taxonomy: 0 ok · 1 usage · 2 precondition/contention ·
  3 no match · 4 denied · 5 failed
- the verb table in `ofan` is the normalizer: TSV from `wm list`/`dom tabs`
  becomes objects, `dom text` becomes `{text}`, `move` reads the verified state
  file, `doctor`/`selftest` are `data:null` with the exit code carrying truth.
Status: fixed

### F33 — No single answer to "where am I"
A fresh session needed five calls (pos, screen, active, list, endpoint scan)
and still had to reconcile monitor origins by hand.
Fix: `ofan state` — pointer, monitor under pointer, focused window with client
rect, window count, CDP endpoints, shot budget. One call, read-only, both human
and `--json`. Verified: `pointer 666 994 · DVI-D-1 1680x1050+0+30 ·
org.kde.konsole 1680x1026+0+54 · 16 windows · 9222,9225,9223 · shots 6`.
Status: fixed

### F34 — Move-then-click is two calls with a race between them
Anything (a human, a notification, a focus change) can move the pointer between
`move` and `click`, and the click lands wherever it landed.
Fix: `ofan click [btn] at X Y` — slam, re-read position immediately before
press, refuse if drift > 2 px (exit 2). One transaction, no window to lose.
Verified: unreachable target refuses and does not click.
Limitation: proves the pointer was on target at press time, not that the UI
changed. Effect verification (before/after capture diff) is still manual.
Status: fixed (position) / open (effect)

### F35 — spectacle could open an interactive selector and hang forever
`shot -w` used `spectacle -u`. It can fall back to "click and drag to select a
region", which sat on screen waiting for a hand that does not exist. `-r` was
also reachable by an agent.
Cause: delegating target resolution to a human-oriented tool.
Fix: `wm under` (KWin clientGeometry contains cursorPos, topmost) + focus +
`-a -S -e`, so `-w` never asks. `-r` now requires `OFAN_HUMAN=1`. Every
`spectacle` call is wrapped in `timeout` (default 20 s, `SHOT_TIMEOUT`) and a
timeout is exit 5, not a hang.
Verified: `ofan --json see -w` -> 1680x1026 origin 0,54 mismatch 0, 1.4 s, no
prompt; `ofan see -r` refuses with usage.
Status: fixed

Also caught in passing: `see -w`'s origin printed 0,0 for a window at 0,54 —
the third instance of one bug (origin hardcoded per-mode instead of derived).
The geometry branch is now keyed on the same set as the capture branch.
