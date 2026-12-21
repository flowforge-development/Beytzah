# query

Talk to an opencode agent out loud. Say **"query"**, ask, say **"query finished"**.
The ask is transcribed, sent to the opencode agent `query`, and the answer is read
aloud, with a desktop notification beside it. Notifications never take focus, so
whatever you are doing keeps going.

```
"query" ── chime ── your ask ── "query finished" ── chime
   │                                                  │
   └ keyword spotter (local, 3.3 MB)                  ├ short, or a free CPU: parakeet (local)
                                                      └ long, or a busy CPU: OpenRouter STT, fastest provider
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
| transcription | local unless the ask is long or the CPU is busy (below) |
| the answer | opencode agent `query`: Nemotron (free), DeepSeek after a screenshot |
| the voice | this machine (piper) |

## Transcription: local or cloud

Each transcription (the ask, and the pause checks that listen for "query finished") goes
local or to the cloud by one rule. Local is **parakeet-110m** (sherpa-onnx, int8, 2
threads, 108 MB). Cloud is OpenRouter's transcription endpoint, asked for its fastest
provider (`provider.sort: "latency"`): `cohere/transcribe-2-nano`, then
`elevenlabs/scribe-v3`, then local if both fail (`QUERY_STT_MODELS`).

**Both sides, counted in seconds of your waiting** (D = seconds of audio). Measured on a
Ryzen 5 2600; "busy" means 8 of 12 threads loaded, standing in for a game:

| | idle CPU | busy CPU |
|---|---|---|
| local wait | 0.0525·D + 0.00025·D² | 0.0855·D + 0.00007·D² |
| CPU taken from the game, as machine-seconds | 0 | 0.175·D core-s ÷ 12 cores |
| cloud wait | 0.37 + 0.027·D | same |
| cloud price, as seconds | $0.0000083·D ÷ $0.005 a second | same |

The money is converted at what a second of your waiting is worth (`QUERY_WAIT_VALUE`,
$0.005, which is $18 an hour). The game's CPU is counted at one machine-second per second
of waiting. The CPU load is read from `/proc/stat` over the ask itself, and the curves
are blended between idle and busy by it.

**Break-even** is the length where the two sides cost the same (one root of a quadratic).
**Local keeps every ask up to 2 × break-even** (`QUERY_STT_BIAS`): that's the bias toward
not spending. The cloud takes the rest.

| CPU | break-even | local up to | local wait there | cloud wait there | spent per ask there |
|---|---|---|---|---|---|
| idle | 13.6 s | 27 s (about 60 words) | 1.6 s | 1.1 s | $0.00023 |
| 40 % | 7.1 s | 14 s (about 30 words) | 1.2 s | 0.8 s | $0.00012 |
| gaming (67 %+) | 5.2 s | 10 s (about 23 words) | 1.0 s | 0.65 s | $0.00009 |

The most the bias costs you is half a second, at the switch point. Every real call rescales
its side's curve: local by how long it took, cloud by its latency and the price in the
reply. So the rule follows this machine and the network. `QUERY_STT=local` or `cloud`
forces one side. The log line shows each decision:
`stt: local · 18.0 s in 1.02s · cpu 8%, break-even 13.0 s × 2`.

Why not whisper? `faster-whisper small.en` pads every ask to a 30 s window, so it never
answers in under 2.4 s, even for three words. With a game running it took 15 to 31 s and
50 to 100 core-seconds per ask. Moonshine-base was about as quick as parakeet but heard
"query" as "weary", which breaks the end-phrase check. On four test asks, words wrong:
whisper 1.6 %, cohere 1.6 %, moonshine 2.4 %, parakeet 4.2 %. Most of every model's
misses were made-up names. On a quiet, noisy 18 s ask, parakeet wrote "rise in five" for
"Ryzen 5" and got the rest right.

- No prompt is sent to the cloud. In testing, a prompt made Cohere four times slower, and
  it made NVIDIA's transcriber answer the question instead of writing it down.
- The key is the OpenRouter key opencode already holds (or `$OPENROUTER_API_KEY`). It is
  read when a request is made and never written anywhere else.
- Cloud asks leave the machine as audio, to OpenRouter and the transcription provider.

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
talking. The screenshot is the monitor under the mouse (`QUERY_SCREEN=monitor|all|window`). It
lives in `$XDG_RUNTIME_DIR` (memory, private to you) and is deleted once the answer
is in. It does leave the machine: it goes to the vision model's provider.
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
query setup                  # venv + models in ~/.local/share/query (~200 MB)
ln -s "$PWD/agents/query.md" ~/.config/opencode/agents/query.md
query doctor                 # every piece, exit 0 when ready
query unit > ~/.config/systemd/user/query.service
systemctl --user enable --now query
journalctl --user -u query -f
```

Settings are environment variables, or `KEY=value` lines in `~/.config/query/env`.
`query -h` lists them: agent, model override, vision model, screenshot area, local or
cloud transcription and its bias, the worth of a second, the cloud models, voice, mic, wake sensitivity,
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
