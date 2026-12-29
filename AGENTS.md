# AGENTS.md — driving this machine

One loop: `screenshot -> controller event -> screenshot`. Evidence is a crop.

Every action returns only:

```json
{"ok":true,"verb":"move","data":{
  "monitor":{"name":"HDMI-A-1","w":1920,"h":1080},
  "pointer":{"x":2500,"y":400},
  "box":"1573x736+1680+0",
  "diff":"…-move.png"}}
```

- `monitor.w/h` are real pixels. A small crop is a small crop, not a small screen.
- `pointer` is always there. `diff`/`box` null when nothing changed.
- Every action returns the union of all changed pixels in the attention monitor
  plus both pointer positions, padded 30 px. Ambient motion (clock, badges) can
  inflate it to the whole monitor. Read the crop before believing it was you.
- Frames include the cursor, so a move is visible.
- Your own shell output changes the screen. A crop at your terminal is you.

Screen, one of two layouts (`screen` prints the live one; check before any
coordinate math):

- Desk (side by side, 3600 wide): `DVI-D-1 0,30 1680x1050` · `HDMI-A-1 1680,0 1920x1080`
- AR specs in (stacked, 1920x2130): `HDMI-A-1 0,0 1920x1080` on top ·
  `DVI-D-1 120,1080 1680x1050` below it

Global layout pixels, client geometry, no shadow. `wm under` = topmost, not
newest. Attention = pointer's monitor.

Web research: `ofan pw search|page|hunt` (Playwright, headless; read-only, no pointer moves).
Read the console log it returns/saves; details in `pwright -h` and `skills/specripper/SKILL.md`.

Rules: click the visible target (keys are text only, chords refused); no press
without an observation (`tap` does aim→observe→press, bare points need
`--confirm`); never invent media (use the app's own picker, generation only if
asked); no processes, no portal; `ofan forget [KEEP]` clears history.

`ofan` speaks the envelope to agents and pipes; a human terminal gets plain
text. `--json` forces it. Detail lives in `friction.md`. Read it when something
fails, not before.
