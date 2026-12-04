# AGENTS.md — driving this machine

One loop: `screenshot -> controller event -> screenshot`. Evidence is a crop.

Every action returns only:

```json
{"ok":true,"verb":"move","data":{
  "monitor":{"name":"HDMI-A-1","w":1920,"h":1080},
  "pointer":{"x":2500,"y":400},
  "box":"360x360+2350+250",
  "diff":"…-move.png"}}
```

- `monitor.w/h` are real pixels. A small crop is a small crop, not a small screen.
- `pointer` is always there. `diff`/`box` null when nothing changed.
- **move/at** return a 360×360 window at the destination. Other actions return
  the changed-pixel bbox — which ambient motion (clock, badges) can inflate to
  the whole monitor. Read the crop before believing it was you.
- Frames include the cursor, so a move is visible.
- Your own shell output changes the screen. A crop at your terminal is you.

Screen: `DVI-D-1 0,30 1680x1050` · `HDMI-A-1 1680,0 1920x1080`. Global layout
pixels, client geometry, no shadow. `wm under` = topmost, not newest.
Attention = pointer's monitor.

Rules: click the visible target (keys are text only, chords refused); no press
without an observation (`tap` does aim→observe→press, bare points need
`--confirm`); never invent media (use the app's own picker, generation only if
asked); no processes, no portal; `ofan forget [KEEP]` clears history.

Detail lives in `friction.md`. Read it when something fails, not before.
