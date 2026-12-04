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
- **Read the image.** There is no `changed` and no `ok:true` substitution for
  looking. The post frame is the evidence. Frames live in
  `~/.local/state/beytzah/screen/`, newest 400 kept, older deleted.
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
