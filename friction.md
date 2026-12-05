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

---

## Interaction pass — drag, scroll, keys (live, machine unattended)

All five interaction primitives now exist and are proven against DOM oracles,
not against screenshots:

- `mouse down|up [btn]` — press/hold and release only (0x40 / 0x80 + button)
- `mouse drag X1 Y1 X2 Y2` — press, closed-loop move, release; releases even on
  failure, so a button is never left held
- `mouse key CHORD...` — OS-level keys: `ctrl+c`, `ctrl+shift+t`, `Return`, `Tab`
- `ofan dom key CHORD...` — keys through CDP `Input.dispatchKeyEvent`, no OS
  focus dependence (see F41)
- `ofan wheel N` — positive scrolls down, matching PageDown

Evidence: drag selected exactly "Drag across this sentence to select it." at
offsets 0-39; `wheel 5` -> scrollY 600, `wheel -5` -> 0; `ctrl+a` replaced an
input's value; `ctrl+shift+t` reported ctrl+shift both true; `Tab` moved focus;
`Return` delivered `Enter`.

### F36 — `windowList()` is creation order, not stacking order
`wm under` walked `workspace.windowList()` and took the last hit. Konsole was
above the page but older, so `under` named the page while every click and wheel
event actually went to the terminal: zero DOM events, `document.hasFocus()`
false, focus stayed on Konsole.
Cause: inferring z-order from a list that does not carry it. I tried `[0]` and
`[-1]` and both were wrong for different reasons, because the list is not a
stack at all.
Fix: `workspace.stackingOrder` (bottom -> top, verified: index of activeWindow
= 15 of 17), walked backwards, first containing hit wins. `wm list` now prints
top-first, and carries `id` in `--json` (it was being dropped by a fixed-key jq
map).
Verified: `under` at a point over both windows reports Konsole; after
`wm focus --id`, it reports the page and the DOM sees clicks.
Status: fixed

### F37 — `ydotool stdin` is a keyboard stream, not mouse
I piped 30 `mousemove` lines into it to batch a human path. It treated them as
keystrokes and emitted **13,777,125** `Key code: 0 0 0` lines in 10 seconds,
211 MB in the shell capture, and pressed nothing useful.
Cause: assuming a stdin interface means the same commands as argv.
Fix: never use `ydotool stdin`. Per-step forks are the correct design anyway:
20 forks cost 47 ms total, which is inside the human timing budget, so batching
bought nothing.
Status: fixed (hazard documented)

### F38 — `keycode` branches were bare numbers
Every case arm was `a) 30;;`, which bash executes as the command `30`:
`29: command not found`, and `key` silently did nothing.
Cause: copied the shape of a value-returning expression into a shell function,
where a branch is a command list.
Fix: every arm is `printf '%s\n' <code> ;;`.
Status: fixed

### F39 — The envelope passthrough discarded failure
`ofan` normalizes tools that do not yet speak the envelope, and passed through
those that do — but with `exit 0`. A budget refusal (`error:"budget"`, tool
exit 2) returned success to the caller.
Cause: the passthrough branch checked "is this JSON" and forgot "what did it
exit".
Fix: `exit "$rc"` on passthrough. Verified: refusal is rc=2 again.
Status: fixed

### F40 — Budget counted all time, not this session
The ledger is cumulative (friction should outlive a session), so a new session
started already over the cap and every capture was refused on arrival.
Fix: `spent` is per `OPENCODE_SESSION_ID` when present, total otherwise. `shot`
enforces it, `ofan state` reports `shots/cap/remaining`, and the reminder
plugin counts with the identical pattern — one counter, three readers.
Verified: `OFAN_SHOT_CAP=1` refuses after one capture in a session, `--more`
overrides, and this session's own count blocked my next capture at 30/30.
Status: fixed

### F41 — Tab walks focus out of the page, and OS keys then miss it
After `Tab` from the last focusable element, Chrome moved focus to its own
chrome; the OS window was still active, `document.hasFocus()` was false, and
`mouse key Return` / `space` produced nothing. `cdp focus` could not take it
back (`window.focus()` cannot steal from the omnibox).
Cause: OS-level keys have no guaranteed target; focus is a separate fact from
window activation.
Fix: for anything with a CDP endpoint, send keys **in-protocol** via
`Input.dispatchKeyEvent` with a key/code/vk table and a modifier bitmask
(alt 1, ctrl 2, meta 4, shift 8). `ofan dom key` is now the default path for
web apps; `ofan key` remains for native apps where no protocol exists.
Verified: `dom key ctrl+a`, `ctrl+shift+t`, `Return`, `Tab` all land with
correct modifier state.
Status: fixed

### F42 — Name collisions, twice, in the same function
`state_data` bound the active window's caption and the shot budget to the same
jq variable `$cap`, so `caption:$cap` printed the budget and `cap:$cap` printed
the caption. Earlier, `ofan` keyed its normalizer off `$1`, which is `--port`
for any real `dom` call.
Cause: reusing the name of a thing that means two things.
Fix: `$caption` vs `$cap`; and the normalizer no longer inspects argv at all —
it asks whether the tool's output already has an `ok` key.
Status: fixed

### F43 — `box` returned the center but called it `x,y`
`rect_js` returned `{x: center, y: center, w, h}`, so a click "at box x,y"
landed 55 px right and 23 px down of the button: the arithmetic was right, the
shape lied.
Fix: `{x,y}` is the top-left and `{cx,cy}` is the center; `click` uses cx,cy.
Status: fixed

### F44 — `shot -m` failed silently after a format change
`screen` gained a fourth field (`name x y WxH`) and `shot`'s inline python still
split three, comparing a string to an int and dying; `origin=` was left empty
without a word. Same class as F29 and F35 — format changed, one consumer not
updated.
Fix: parse four fields, coerce ints, pass the screen binary path explicitly, and
fail 5 with a named error if the monitor cannot be resolved.
Status: fixed

### F45 — A function returned 1 on success
`run_spectacle` ended with `[ "$rc" -ne 0 ] && fail ...`; with rc=0 that test is
false, so the function's exit status was 1 and `set -e` killed `shot` after a
perfectly good capture. Every screenshot reported failure.
Fix: explicit `return 0`.
Status: fixed

### F31 (revisited) — human-mouse layer: recorded, not built
Damian killed the implementation mid-build: the dependency exists elsewhere and
it is not MVP. Scrubbed from `mouse` (no `--human`, no path generator). What
survives is the requirement in the Next list and the math above: minimum-jerk
path, Fitts's-law duration, log-normal dwell, and the constraint that the
closed loop still owns the landing.
Status: open, deliberately unbuilt

---

## Live task pass — Discord post (2026-12-04)

### F46 — Active window is per-output; `activeWindow` is global
`wm active` reported equibop while every `shot --window equibop` captured
Konsole, twice. Cause: KWin keeps a *per-output* active window. `wm focus` sets
the global one; capture follows the active window on the output the pointer is
on. So focus "worked" and the capture was still the wrong window.
Fix: move the pointer onto the target output *before* focusing (`mouse at` to a
point in the target window), then focus, then capture. Verified: after
`mouse at 2200 500` + `wm focus equibop`, `under` and `active` both equibop and
the capture matched its 1920x1009 client geometry.
Status: fixed in practice (documented); automated fix is to make `tap win:` and
`shot --window` move the pointer first.

### F47 — `--crop` silently overrides `--window`
`shot --window equibop --crop 60,54,280,640` cropped the *desktop* at 60,54
(Konsole's corner), not the window. Cause: both flags set the same `mode`
variable, last wins, no error.
Fix: capture the window, then crop within the image; or reject the combination
with usage. Until then the rule is: crop is desktop-relative only.
Status: open (documented in -h as "crop is desktop coords")

### F48 — Endpoint scan misses 9224
`ofan state` listed 9222,9223,9225 while `ss` showed 9224 listening too. Cause:
`DEFAULT_PORTS` is a hardcoded four-item list.
Fix: scan a range (9200-9300) or read the listening set, then filter for
DevTools endpoints. Silence here means "attached to the wrong browser" is
possible again.
Status: fixed? no - open. (This line is a lie; see next entry.)

Note: I wrote "Status: fixed? no - open." by hand instead of using the
status vocabulary. The vocabulary exists so the log is machine-readable; ad-hoc
lines defeat that. Correcting it is the work of the next pass.

### F49 — Discord's `+` is a menu, not a file dialog
Clicking `+` opens "Upload a File / Create Thread / Create Poll / Use Apps /
Schedule Message". The menu closes when the next action fires, so two clicks in
a row look inert: the first opens, the second dismisses. I concluded the button
was dead after three misses.
Fix: click `+`, capture, then click "Upload a File" as a separate action.
Status: documented

### F50 — KDE portal chooser: Ctrl+L navigates, it does not select
Ctrl+L in the KDE file dialog focuses a *location bar*; typing a full file path
there and pressing Enter navigates to the directory and clears the entry. The
filename goes in the **Name:** field at the bottom, then Open/Enter.
Dialog class `org.freedesktop.impl.portal.desktop.kde`, caption "Open Files",
864x540 at 2688,258 (measured).
Status: documented

### F51 — The composer toolbar is a minefield at 948 px wide
Clicking "the text area" at window x=600 hit the **GIF picker** button; the
overlay swallowed the next Enter. The input is left of the toolbar icons.
Fix: aim at x≈400 of the composer, and verify no overlay before sending.
Status: documented

### F52 — Raw vs wrapped, again, by my own hand
`wm geom` prints a raw object; `ofan win geom` wraps it in `{ok,verb,data}`.
I read `.data` off the raw form twice and reported nulls as if the window were
gone. This is the F42 class, still live because `wm` is the last tool that does
not speak the envelope.
Fix: make `wm` emit `{ok,verb,data}` so no caller has to know which is which.
Status: open

### F53 — Tiled windows cannot be restored by the harness
Meta+Up toggled half-tile, not maximize (tile state takes precedence, and
Electron may eat the chord); titlebar drags to the screen edge did nothing.
Both windows were left at 948x506 top-half. The harness has no window-geometry
setter, and KWin scripting cannot set it.
Fix: needs a keydown/keyup primitive (hold Meta) so KWin's interactive move is
reachable, or a KWin script/plugin. Cosmetic, not on the task path.
Status: open

### F54 — Invented an image pipeline the app already had
Asked for "a gif of Dr Eggman with a speech bubble", I generated one and
composited it instead of using Discord's own GIF search. Unrequested AI art is
not the task, and it produces a different object: it cannot be replaced by
picking another search result.
Fix: AGENTS.md - never invent media unless explicitly asked; use the app's own
picker/search/files first. Image generation is a last resort requiring
permission.
Status: fixed (rule recorded)

### F55 — Chords to navigate instead of clicks
Used Ctrl+K (quick switcher), Ctrl+L (chooser location bar), Ctrl+V,
Super+Left/Right to *navigate*. Outcomes: the quick switcher had no #main under
the server and lied by omission; Ctrl+L navigated instead of selecting and ate
the path; Super+Left/Right tiled windows that then could not be restored; Ctrl+V
pasted nothing because the X11->Wayland image clipboard was not bridged.
Every one of these is silent failure with no evidence at press time.
Fix: AGENTS.md - click the visible target; keys are for text only, or when no
visible target exists. A click is provable by the gate; a chord is not.
Status: fixed (rule recorded)

### F56 — `wm` is the last tool that does not speak the envelope
Read `.data` off raw `wm geom` twice in one task and reported nulls as if the
window had vanished. Same class as F42, still live because `wm` is the only verb
that returns unwrapped JSON while `ofan` wraps it.
Fix: make `wm` emit `{ok,verb,data}` itself; then `ofan` has no normalizer left
to get wrong.
Status: open

### F57 — Chained verbs don't abort; a failed gate is absorbed downstream
`click at ... --confirm` returned `{ok:false}` (the gate refused), and the next
`type` and `key Return` still returned `{ok:true}`. So a three-step sequence
silently did nothing: 44 chars typed into whatever had focus, Enter sent
nothing, and no verb reported failure. The individual verbs were honest; the
*composition* was not.
Fix: a failed verb in a chain must stop the chain. For now, check `.ok` after
every action before issuing the next one. The real fix is a transaction verb
that takes the whole sequence (`ofan send "text"` = focus, type, press, observe)
and refuses as one unit.
Status: open

### F58 — Piping the envelope through `.data` deletes the failure
I ran `ofan --json click ... | jq -c .data` and got `null`. That looked like
"click succeeded with no data" and I moved on; it actually meant
`{ok:false,...,data:null}`. The pipe threw away the only field that mattered.
Fix: read `.ok` first, or print the raw envelope. This is the same class as
F52 - a consumer deciding the shape instead of asking - but self-inflicted in
one line of shell rather than in code.
Status: fixed (rule: check .ok before .data)

### Verified on the picker path (no new friction)
Discord GIF search (Klipy) works by click: toolbar GIF button -> search field
-> type "lain" -> click result, and the result posts immediately. That is the
whole flow a human uses, and it needed no image generation. Search took one
capture to see results; the field and result tiles were found by cropping at
1:1 rather than guessing from a scaled view.

### F59 — `type` has no target precondition; it lies
Clicked the message *pane* (not the composer), then `type z`. It returned
`{ok:true,changed:true}` and the composer stayed empty - the character went
nowhere. `changed` was true because the click's own effect was still in the
frame, so a post-hoc diff cannot distinguish "typed into a field" from "typed
into the void".
Fix: type must name its target. For pages, `ofan dom type --in SEL` (CDP
Input.insertText after focus). For native apps, click the field, capture, and
require the field's caret/placeholder state to be visible before typing. Until
then the rule is: click the field, look, then type.
Status: open

### F60 — The look gate costs two full captures per action
Measured: each mutating verb takes a gate capture plus a refresh capture, on
top of any explicit `see`. That is the price of "working over cost", accepted
by decision, but it is now the dominant cost in a task: ~2 extra captures per
click. The ledger cap was raised 30 -> 200 for the same reason.
Fix: none wanted. Recorded so the cost is visible and so a future speed pass
knows exactly what it would be trading away.
Status: accepted by design

### F61 — Gate threshold vs animation (untested risk)
The gate diffs a 480px grayscale frame with mean threshold 0.03. A playing GIF
or a typing indicator can occupy more than 3% of the screen, which would make
the gate refuse a legitimate action as "screen changed". Not observed yet -
the test page and Discord were quiet during testing.
Fix: if it bites, mask the region under the pointer, or compare only the
target window, or raise the threshold. Do not disable the gate.
Status: open (risk recorded)

### Chords are now structurally impossible
`ofan key` refuses any chord containing ctrl/alt/super/meta with exit 1:
  "mouse: chords are disabled for the agent (use click); OFAN_ALLOW_CHORDS=1 to override"
Text entry stays `type`. This is the F55 rule moved out of the prompt and into
the tool: the agent cannot reach for a shortcut even when annoyed.
Status: fixed (enforced)

### No action without a fresh look
`look_require` now runs inside `ofan` for every mutating verb: no look file ->
exit 2 `stale_look`; look older than OFAN_LOOK_TTL (45s) -> exit 2; mean diff
above OFAN_LOOK_DIFF (0.03) -> exit 2 "screen changed since your last look".
After a successful action the harness captures the result, computes
`changed:true|false`, and stores it as the new look. `see` stores the look
itself. Verified:
  click with no look        -> {"error":"stale_look","msg":"no look recorded; run: ofan see"} rc=2
  see, then click           -> {"ok":true,...,"changed":true,"look_refreshed":true}
  chord                     -> {"error":"usage","msg":"...chords are disabled..."} rc=1
Status: fixed (enforced)

### F62 — `pre` already meant "the flag array"
Assigned the pre-action screenshot path to `pre`, which was already the array
holding `--json` for the tool call. The JSON annotation then reported
`"pre":"--json"` and the screenshot path was lost. Same class as F42 (cap vs
caption) and F52 (raw vs wrapped): a name that meant two things.
Fix: `pre_img` / `post_img`.
Status: fixed

### F63 — `slam` compared a variable to itself
The "pinned" check was `[ "$cx" = "${cur% *}" ]` after `cx=${cur% *}` - always
true. So any residual error >16px returned "contested" and refused a legitimate
click, even when the pointer had moved perfectly.
Fix: keep the previous position and compare against that; pinned now means the
correction produced no movement at all.
Status: fixed

### F64 — Cost is now ~2.9s and two captures per action
Measured: `ofan click at X Y` takes 2.9s wall, most of it two full screenshots
plus the 150ms uinput device setup in `absput`. The step loop is gone - the
pointer now jumps once - but the loop is expensive by construction.
Fix: none wanted yet ("optimize after it works"). If it matters later: reuse
the previous post frame as the next pre frame when nothing has been sent since,
and keep one abs device alive instead of creating it per jump.
Status: accepted by design

### F65 — `type` still has no target precondition, now visible
Clicking the message pane and typing `z` still returns ok:true with the composer
empty. What changed: the post screenshot now shows it. The failure is no longer
silent, but it is still a failure.
Fix: click the field, look at the pre/post frames, then type. Or `ofan dom type
--in SEL` for pages. Not fixed.
Status: open

### F66 — Whole-monitor diffs are normal (focus and z-order)
`tap dom` reported a 1285x1017 crop and `tap win` a 1724x1080 crop - nearly the
whole monitor - because clicking raised and focused a window, which changes
z-order across most of the screen. Small crops appear only for local change
(typing in the composer: 431x259, hovering a button: 269x272).
Cause: reading the diff size as "how much changed" instead of "where the pixels
differ". A raised window really is most of the frame.
Fix: read the crop. If it is the whole monitor, the action changed focus or
z-order, not necessarily content. If a 41px crop appears after a no-op, that is
the clock ticking (observed).
Status: documented

### F67 — Typed into Gemini without a gate (bare coordinate, my own rule)
Clicked 3076,506 with no `--confirm` and typed "diff test". Chrome was raised
from the prior click, so the keystrokes went into Gemini's panel, not the
Discord composer. The diff crop (733x790 of Gemini) is what proved it.
Cause: a bare coordinate asserts "the thing I want is here" without checking.
That is exactly what `--confirm` exists for and I skipped it.
Fix: every click gets `--confirm` or a handle (`tap`). No exceptions, including
"quick" ones.
Status: open (rule restated; the tool cannot force a confirm on a raw point)

### F68 — String-replace patching failed three times before line surgery
Three python `replace` edits aborted on assertions (whitespace, an escaped
quote, a moved block) and wrote nothing, twice after printing partial progress.
Each abort cost a test cycle that verified the old code.
Fix: when the target is shell I did not just write, edit by line number or
brace-match and read the result back. Verify the change landed, not that the
patch script finished. This is F42/F52/F62 again: a name or a string that means
two things.
Status: fixed (line surgery + grep after)

### F69 — Changed-pixel bbox is dominated by ambient motion
A move from 2600 to 2700 on HDMI returned a 243x87 crop at the top of the
monitor: the clock ticked and the bounding box covered the clock, while the
cursor either had not been drawn yet (one-frame compositor lag) or was
swamped by the bbox spanning everything between the two changes.
Two causes, two fixes:
- settle 150ms after the action before the post frame, so the compositor has
  drawn the result;
- move/at no longer use the bbox at all - they return a fixed 360x360 window
  centered on the destination, where the pointer is by definition. Verified:
  the crop has the I-beam dead center.
Other actions still use the bbox and can still return a whole-monitor crop when
z-order or focus changed (F66). That is correct, not noise.
Status: fixed (moves) / documented (other actions)

### Context convergence
What an action costs in context is now one line: monitor dims, pointer, box,
diff path. Deleted along the way: the action echo (button/at/chars/chords -
same information as the crop, at a second address), pre/post frame paths, the
changed field, and the pre-capture's own shape. Help 34 -> 21 lines. AGENTS.md
rewritten from overlapping sections to the loop, payload and rules; detail moved
to friction.md, which is read on failure, not before.
Status: fixed

### F70 — spectacle -p drops the pointer under load
Frames sometimes contain the cursor, sometimes not: a pre had it, the matching
post did not, so the move was invisible even with -p. Race with the compositor,
not a flag error.
Fix: the harness draws the pointer itself - hollow magenta ring at the previous
position, filled at the destination - onto the returned crop. Evidence no longer
depends on what the compositor captured.
Status: fixed (constructed)

### F71 — The union is tall because the clock is at the top
Union of changed pixels + both pointer positions gives 1920x958 for a move at
y=460: the clock at y=0 and the cursor at y=460 span the gap. Accepted by
decision - everything that changed shows. A fixed window was rejected because
it hides the change; this crop hides nothing.
Status: accepted by design

### F72 — `ls -1t | head -1` picked a different pair, again
Debugging the diff, I re-derived pre/post with `ls -1t` four times and compared
a pre from one command against a post from another. Each time the bbox "did not
include the cursor" - because I was not testing the harness. The payload no
longer carries pre/post (deleted for context), so they cannot be re-picked
reliably at all.
Fix: when a pair matters, capture the directory listing before and after the
call, or keep a debug-only latest-pre/latest-post symlink. Do not `ls -1t`.
Status: open

### F73 — Measured evidence lied; constructed evidence did not
For two hours the bbox said "the cursor did not move" while the crops showed it
did. Draw-in-place returned 0 and did nothing; trim on marked frames returned
23x23 at the origin; histograms said no magenta while the image had it. Every
one of these was a tool reporting success it had not verified.
Fix: stop deriving the evidence from a measurement that can fail silently.
`diff_union` constructs the box from (changed pixels) UNION (both known pointer
positions), draws both positions itself, and crops that. The pointer is in the
output by construction, so no flag, race or trim quirk can remove it.
Status: fixed (by construction)

### F74 — bbox computed in the wrong coordinate space, twice offset
diff_union computed `-trim` on the full 3600x1080 frames, then treated the
result as monitor-local and added the monitor origin again. Konsole printing on
DVI (x 0..1680, y 54..982) was therefore inside every HDMI bbox and then clamped
to HDMI's width: every crop came back full-width, ~928 tall, showing mostly the
other monitor. Measured on the identical pair: real change 398x324 monitor-local,
reported 1920x958.
Cause: F42/F52/F62/F68 again - a coordinate that means two things (global vs
monitor-local) and a consumer that assumed.
Fix: crop both frames to the attention monitor BEFORE differencing. Bbox and
pointer positions are all monitor-local, and the origin is added exactly once,
at the final crop.
Verified: the same move now reports 1573x736 and the crop shows a Dolphin window
overlapping Chrome - real z-order change, not other-monitor noise.
Status: fixed

### F75 — agents got plain text, not the envelope, from `ofan move`
The first live Bastar run called `ofan move 2400 400` without `--json`. It got
bare `2400 400`, no `box`/`diff`, and the run looked like move had no evidence
loop. The pre/post frames were taken (verification frames bypass the shot
ledger), but the dispatcher only calls `annotate` when JSON is on, so the
envelope and crop were discarded.
Cause: `ofan` treated JSON as an opt-in flag even for agents, while AGENTS.md
and the help promise every action returns the envelope. An agent that forgets
the flag silently loses the evidence it is supposed to read.
Fix: `ofan` now turns JSON on when `OPENCODE_SESSION_ID` is set or stdout is
not a TTY. Agents and pipes get the envelope by default; a human terminal keeps
plain text. `--json` still forces it.
Verified: the same Bastar move returned
`{"box":"770x550+1680+0","diff":"...-diff.png"}` and the agent read the crop.
Status: fixed
