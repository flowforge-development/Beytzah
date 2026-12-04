# AGENTS.md — rules for driving this machine through Ophanim

Operating contract for any agent using `ofan`. These are corrections from live
use, not preferences. Read before acting.

## Interact by sight, not by chord

**Click the visible target. Keys are for text, and only text.**

- Do not use keyboard shortcuts to *navigate* — no `Ctrl+K`, `Ctrl+L`,
  `Super+Left`, no quick-switcher. Those were used and they cost time: a chord
  that lands in the wrong focus, or that the app reinterprets, fails silently
  and gives no evidence.
- A click on a visible thing is self-evident: the target is on screen, and the
  pre-press gate can prove what is under the pointer. A chord proves nothing.
- Use keys only to enter text (`type`) or when there is genuinely no visible
  target (a locked input, a native dialog with no clickable field).
- This machine is a custom setup and its software changes. Anything that
  depends on a class name, a window id, or a shortcut surviving a config change
  is fragile. What is on screen right now is not.

## Never invent media

**Do not generate images, audio, or video unless the user explicitly asks.**

- Use the app's own media features first: Discord has a GIF search, emoji,
  stickers, uploads, existing files. That is what a human does.
- If a task needs a picture, search or pick from what exists. Generating an
  image is a last resort and requires explicit permission.
- A generated GIF is a different object from a searched GIF: it does not come
  from the library the user meant, and it cannot be undone by picking another
  result.

## No processes, no portal

- Do not start, manage, or negotiate processes to accomplish UI work. Act on
  the screen.
- No xdg-desktop-portal in the agent path. It prompts per session and cannot
  remember a bare binary. If a capability needs a broker, delete the
  requirement instead of fighting the broker.

## Enforced by the harness, not memory

The loop is three things and nothing else:

```
screenshot -> controller event -> screenshot
```

- **Every action captures before and after, for you.** `ofan click/move/at/
  type/key/down/up/drag/wheel/tap` take a full-screen capture before acting and
  another after, and return both paths as `data.pre` and `data.post`. If the
  pre-capture fails, the action does not happen. You cannot act blind, and you
  do not have to remember to look.
- **You get a diff crop, not the frames.** Inside the attention monitor (the
  one under the pointer), the harness compares before/after and returns a crop
  of the changed region padded 30px, as `data.diff` with `data.box` and
  `data.monitor`. If the whole monitor changed, the whole monitor shows. Read
  the crop; it is the evidence. Ambient motion (a clock, a spinner) can appear
  in a crop you did not cause - check *what* changed, not just that something
  did.
- **Two outputs, different rules.** DVI-D-1 is at 0,30 (1680x1050); HDMI-A-1 is
  at 1680,0 (1920x1080). The left output starts 30px lower. Absolute input has a
  100px dead gap at x=1680 and is capped ~100px short of the right edge; the
  closed loop still lands. Attention follows the pointer, so move it onto the
  output you mean to act on.
- **History is ringed at 400 frames.** `ofan forget [KEEP]` deletes them (default
  keeps 0). Do it when a task ends; do not carry frames between tasks.
- **The mouse snaps.** One absolute jump, at most one read and one correction.
  No step loop, no gain learner, no visible stepping.
- **No chords.** `ofan key` refuses ctrl/alt/super/meta with exit 1. Text is
  `type`; navigation is `click`. `OFAN_ALLOW_CHORDS=1` is for a human.

## Verify, then press

- No press without a pre-press observation of the press point (I0). Use
  `ofan tap` for handles, or `--confirm` for a raw point.
- After acting, observe again and report `changed:true|false|unknown`. `false`
  is trustworthy; `true` means "something moved", not "your thing worked".
- When a target is not there, say what *is* there. A named refusal ends the
  search; a guess starts a theory.

## Coordinates

- Global layout pixels, origin top-left. Window boxes are client geometry, no
  shadow. `wm under` is the topmost window under the pointer — and KWin keeps a
  *per-output* active window, so move the pointer onto the target output before
  focusing or capturing.
- Measure the screen; do not assume a monitor starts at 0,0 or that a window's
  class is stable across sessions.
