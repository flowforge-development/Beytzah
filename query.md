# query

Talk to an opencode agent out loud. Say **"query"**, ask, say **"query finished"**.
The ask is transcribed, sent to the opencode agent `query`, and the answer is read
aloud, with a desktop notification beside it. Notifications never take focus, so
whatever you are doing keeps going.

```
"query" ── chime ── your ask ── "query finished" ── chime
   │                                                  │
   └ keyword spotter (local, 3.3 MB)                  └ OpenRouter STT, fastest provider (cohere nano)
                                                                       │
                                                                       ▼
                                          opencode run --agent query (Nemotron, or DeepSeek
                                                                       │  once a screenshot is in)
                                      notification (updated in place) ◀┤
                                      piper voice (local) ◀────────────┘
```

| piece | where it runs |
|---|---|
| wake word, "query finished" spotter | this machine, always: nothing leaves it until you say "query" |
| transcription | OpenRouter, fastest provider (below) |
| the answer | opencode agent `query`: Nemotron (free), DeepSeek after a screenshot |
| the voice | this machine (piper) |

## Transcription: cloud only

Every transcription (the ask, and the pause checks that listen for "query finished",
which send only the last 5 seconds) goes to OpenRouter's transcription endpoint, asked
for its fastest provider (`provider.sort: "latency"`): `cohere/transcribe-2-nano`, then
`elevenlabs/scribe-v3` (`QUERY_STT_MODELS`). If neither answers, the ask is reported as
lost, not guessed at.

Why there is no local transcriber: the decision was worked out with the
[read framework](math/read.md), and the cloud won every comparison. Measured on a Ryzen
5 2600:

| | 3-word ask | 18 s ask | with a game running |
|---|---|---|---|
| faster-whisper small.en (local) | 2.4 s | 3.8 s | 15–31 s, 50–100 core-seconds taken from the game |
| cohere/transcribe-2-nano (cloud) | 0.45 s | 0.85 s | same: the CPU isn't used |

- Whisper pads every ask to a 30 s window, so it can never be quicker than 2.4 s.
- Cohere costs about $0.0000083 per second of audio, about 3 cents per hour of talking.
  Pricing a second of waiting at even half a cent, that's 0.002 s of "waiting" per
  second of audio. It never closes a 2-second gap.
- Accuracy was the same on four test asks: 1.6 % of words wrong for both.
- Faster local engines (parakeet, moonshine) were tried. They are quick, but less
  accurate, and they add a model to keep. Moonshine heard "query" as "weary".
- No prompt is sent. In testing a prompt made Cohere four times slower, and it made
  NVIDIA's transcriber answer the question instead of writing it down.
- The key is the OpenRouter key opencode already holds (or `$OPENROUTER_API_KEY`). It is
  read when a request is made and never written anywhere else.
- After "query", your voice leaves the machine as audio, to OpenRouter and the
  transcription provider. The wake word is heard locally, so nothing is sent before it.

## Depth: simple · fog · lore

The agent (`agents/query.md`) decides how much you want before it writes a word, and
says which on its first line. That line is never read aloud.

| depth | you want | you get |
|---|---|---|
| simple | the answer | one sentence: `43.2.` |
| fog | what is going on | three to six sentences: what it is, where it stands, the details that matter |
| lore | the full scoop | as deep as it goes, researched, ordered for listening, sources shown but not read |

Short asks get short answers; that is the main rule. "More" or "lore" right after an
answer goes deeper on the same thing (see Sessions).
The agent also does file and coding work from your home folder. Deleting files,
sudo, `git push`, systemctl and the like are denied in its permissions.

## Sessions

Follow-ups share one opencode session, and nothing outlives it: a session ends on a
voice command, after 2 hours of quiet (`QUERY_FOLLOWUP`), or when query stops, and
is then **deleted** from opencode. The ids of live sessions are kept in
`~/.local/state/query/sessions`, so whatever a crash leaves behind is deleted on the
next start. `query ask` and `query look` are one-shots: their session goes when they exit.

Voice commands are said after "query" and need no "query finished": the transcriber
acts on them at the first pause. They count only as the whole ask, so "how do I end a
session in tmux" is still a question.

| say | does |
|---|---|
| "new session" · "start over" · "clear the context" | ends this session; the next ask starts fresh on the agent's model |
| "new session, what's …" | the same, then sends the rest as the first ask |
| "end session" · "terminate / close / kill session" | ends and deletes it |
| "session status" · "which model" · "are you on DeepSeek" | says the model, the number of asks, the age |
| "stop" · "cancel" · "never mind" | closes the ask and says nothing |

## The screen

An ask about the screen ("query, look at my screen, tell me the math to position this
right… query finished") carries a screenshot. The notification steps aside first so
it isn't in the picture. The screenshot summons a vision model (`QUERY_VISION`,
default `openrouter/~deepseek/deepseek-flash-latest`), because the OpenCode free tier
refuses images, even for Nemotron VL. For the fastest DeepSeek provider, add a `:nitro`
model to `~/.config/opencode/opencode.json` and point `QUERY_VISION` at it:

```json
"providers": { "openrouter": { "models": { "deepseek-flash-nitro": {
  "modelID": "~deepseek/deepseek-flash-latest:nitro",
  "capabilities": { "tools": true, "input": ["text", "image"], "output": ["text"] } } } } }
```

```sh
echo QUERY_VISION=openrouter/deepseek-flash-nitro >> ~/.config/query/env
```

Every ask after it stays on DeepSeek until the
session ends: "new session" goes back to Nemotron. While it is on DeepSeek, every
notification title says **DeepSeek**, and every 30 minutes (`QUERY_REMIND`, 0 = never)
the voice says "Still on DeepSeek. Say new session to switch." That reminder is a fixed
line on a timer in the listener, not a model call, and it waits until nothing else is
talking.

The screenshot is one image of every monitor side by side (`QUERY_SCREEN=all`; or
`monitor`, the one under the mouse, or `window`). Query only needs the context, so
the whole screen is one picture.

**Only what changed is sent again.** The first screen ask in a session sends the whole
screen. After that, query diffs the new screenshot against the last one the model saw
(ImageMagick: difference, gray, threshold 5 %, bounding box; this is Ophanim's
`diff_union`, on the whole frame) and sends the diff: the new screenshot cut to exactly
the box that changed, with its position. If nothing changed, it sends no image, just a note saying so. A follow-up
about the same screen costs a small crop, not the whole picture again. To keep it from
missing open things, a screen ask sends the whole screen again when the model's last full
view is older than 5 minutes (`QUERY_SCREEN_FRESH`), and in every new session.

Query never looks at the screen on its own. A screenshot is taken only when you ask about
the screen (or run `query look`): no background capture, no timer.

Capture uses KDE's spectacle. On another desktop or OS, set `QUERY_SHOT` to your own
command that writes a PNG to `{out}` (e.g. `grim {out}`, `gnome-screenshot -f {out}`,
`screencapture -x {out}`). The diff needs `magick`; without it every screenshot goes
whole. Screenshots live in `$XDG_RUNTIME_DIR` (memory, private to you): crops are
deleted once the answer is in, and the last full view is kept only until the session
ends. They do leave the machine: they go to the vision model's provider.
`query look [TEXT]` does the same from a terminal or a hotkey.

Phrases that attach it: "my/the/this screen", "on screen", "see/read/share … screen",
"screenshot", "what am I looking at". "Screen recorder" or "a screen reader" do not.

## Ending an ask

Two listeners wait for "query finished": the keyword spotter (instant), and the
transcriber, which reads the ask so far at every pause of 1.5 s and sends it if it
ends with the phrase. An ask that is never closed is **dropped, not sent**, after
20 s of quiet (`QUERY_QUIET`). The notification shows what was heard. So a "query"
said in passing costs nothing.

Saying "query" while it is answering cuts the answer off and starts a new ask.
`query hush` stops the voice from a terminal or a hotkey.

## Set up

```sh
query setup                  # venv + models in ~/.local/share/query (~90 MB)
ln -s "$PWD/agents/query.md" ~/.config/opencode/agents/query.md
query doctor                 # every piece, exit 0 when ready
query unit > ~/.config/systemd/user/query.service
systemctl --user enable --now query
journalctl --user -u query -f
```

Settings are environment variables, or `KEY=value` lines in `~/.config/query/env`.
`query -h` lists them: agent, model override, vision model, screenshot area, the
transcription models, voice, mic, wake sensitivity,
voice/notification/chime on or off, the DeepSeek reminder, session idle limit, quiet
and length limits. `query doctor` also checks for the OpenRouter key.

## Tuning the wake word

`query wake FILE.wav` runs a recording through the same turn-taking as `listen` and
prints what fired, and when. The spellings are the model's own pieces for the words,
from its `bpe.model`, plus how the model hears a stressed "Query" at the start of a
phrase (`QU E ER Y`, found by running it as a plain recognizer). If your "query" is
missed, record yourself and check how the model hears it the same way. `QUERY_SENS`
above 1 wakes easier.

The mic is boosted before the spotter (automatic gain, peaks to ~0.4, at most 30×):
desktop USB mics often deliver speech at a few % of full scale. From Nihillum, which
found the same thing on a phone.

## House rules

`query listen` is a long-running listener: the one deliberate exception to Beytzah's
no-daemons rule, because a wake word has to be listened for. Everything else is a
plain command.

Needs: opencode, PipeWire or PulseAudio (`parecord`, `pacat`), `notify-send` for the
notification, python3, and `uv` or `venv` for `query setup`.
