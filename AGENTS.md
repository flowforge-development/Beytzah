# AGENTS.md — how to drive this machine

One loop, one verb per action, evidence is a cropped screenshot.

```
screenshot -> controller event -> screenshot
```

## Every action returns only this

```json
{"ok":true,"verb":"move","data":{
  "monitor":{"name":"HDMI-A-1","w":1920,"h":1080},
  "pointer":{"x":2500,"y":400},
  "box":"46x65+1680+0",
  "diff":"/home/damian/.local/state/beytzah/screen/…-diff.png"}}
```

- `monitor.w/h` are pixel dimensions. A small `box` is a small crop, not a small
  screen. Compare against it before concluding anything about layout.
- `pointer` is always present. `box`/`diff` are null when nothing changed.
- The frames include the cursor, so a move is visible as a crop where it went.
- Your own shell output changes the screen. A crop at your terminal is you.
- Read the crop. There is no `changed` field; the image is the evidence.

## Screen rules

```
DVI-D-1   0,30   1680x1050      HDMI-A-1   1680,0   1920x1080
```

DVI starts 30 px down, HDMI at y=0. Coordinates are global layout pixels;
window boxes are client geometry, no shadow. `wm under` is topmost, not newest.
Attention = the monitor the pointer is on. Absolute input caps ~100 px short of
the right edge and has a 100 px dead gap at x=1680; `absmap` compensates and the
closed loop lands anyway.

## Rules

- **Click the visible target.** Keys are for text only; chords are refused.
- **No press without a fresh observation.** `tap HANDLE` does aim → observe →
  press. Bare coordinates need `--confirm`.
- **Do not invent media.** Use the app's picker/search/files. Generation only if
  explicitly asked.
- **No processes, no portal.** Act on the screen.
- **History:** `ofan forget [KEEP]` deletes frames. Do it when a task ends.

Details that are not needed per action live in `friction.md`.
