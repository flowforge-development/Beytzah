# locksmith — config-driven encryption + runtime-unlocked keys

`locksmith` encrypts files and line-oriented vaults from a config. The crypto
software is pluggable (`age` by default; swap templates for `rage`, `gpg`, …).
Keys are made with that software's keygen, then stored **obfuscated**: the
secret is split into XOR shares in the config; no share alone is the key, and
only the XOR of all shares reassembles it — in a `/proc/self/fd` memory file
at runtime. The plaintext key is never written to disk.

```sh
addcmd locksmith
locksmith -c ~/.config/locksmith/config.json init
locksmith -c ~/.config/locksmith/config.json gen messages
locksmith -c ~/.config/locksmith/config.json status
```

Default config: `~/.config/locksmith/config.json` (override `-c PATH` or
`LOCKSMITH_CONFIG`). `-c` goes **before** the subcommand.

## Config

```json
{
  "tools": {
    "keygen": "age-keygen",
    "encrypt": "age -r {recipient}",
    "decrypt": "age -d -i {identity}",
    "public": "age-keygen -y {identity}"
  },
  "keys": {
    "messages": {
      "recipient": "age1…",
      "secret": {"scheme": "xor-shares", "shares": ["<b64>", "<b64>"]}
    }
  },
  "vaults": {
    "messages": {
      "path": "~/.local/state/app/messages.age",
      "key": "messages",
      "format": "jsonl"
    }
  }
}
```

| field | meaning |
|---|---|
| `tools.keygen` | command that prints a new secret key (default `age-keygen`) |
| `tools.encrypt` | argv template: stdin plaintext → stdout ciphertext; `{recipient}` |
| `tools.decrypt` | argv template: stdin ciphertext → stdout plaintext; `{identity}` |
| `tools.public` | argv template: `{identity}` → stdout public key |
| `keys.<name>.recipient` | public key / recipient used for encryption |
| `keys.<name>.secret` | obfuscated secret: `xor-shares` + base64 shares |
| `keys.<name>.identity_file` | alternative: path to an existing identity file |
| `vaults.<name>.path` | encrypted file location |
| `vaults.<name>.key` | which key encrypts/decrypts it |
| `vaults.<name>.format` | `raw` (default) or `jsonl` |

Templates are parsed shell-free (`shlex`); placeholders are substituted per
token. To use another tool, change the templates — the engine only knows
"stdin in, stdout out". Example with rage:

```json
"tools": {
  "keygen": "rage-keygen",
  "encrypt": "rage -r {recipient}",
  "decrypt": "rage -d -i {identity}",
  "public": "rage-keygen -y {identity}"
}
```

## Commands

| command | what |
|---|---|
| `init [--force]` | write a starter config |
| `gen NAME [--shares N]` | run `tools.keygen`; store recipient + obfuscated secret shares in config |
| `seal VAULT [-i FILE] [-o FILE]` | encrypt stdin/file into the vault path (atomic, 0600) |
| `open VAULT [-i FILE] [-o FILE]` | decrypt the vault file to stdout/file |
| `append VAULT [TEXT]` | append one JSON line to a `jsonl` vault (decrypt → append → encrypt under a lock) |
| `read VAULT [--last N] [--since SEC] [--since-ts EPOCH]` | decrypt and print `jsonl` rows, filtered by `ts` |
| `status [--json]` | config, tools, recipients, vault state — never secrets |

Exit codes: `0` ok · `2` error (config, tool missing, decrypt failure).

## Wiring it into software

Pipe-first, so anything can use it:

```sh
# raw blob
printf 'secret' | locksmith -c app.json seal notes
locksmith -c app.json open notes

# record vault (jsonl): append a message, read the last hour
locksmith -c app.json append messages '{"ts": 1797390141, "type":"context", "source":"discord", "text":"…"}'
locksmith -c app.json read messages --last 4 --since 3600
```

`append`/`read` make an encrypted append-only message lane: the software never
writes plaintext messages to its own logs; it hands rows to locksmith and reads
them back through it. See `Bastard-Alignment` (`lib/align_core.py`) for a live
wiring example: the harness keeps its key shares in `config/locksmith.json` and
unlocks the `messages` vault in memory to build check-ins.

## Threat model — read this

- **At rest:** the vault file is real `age` ciphertext. Reading it requires the
  secret key (or breaking age's X25519/ChaCha20-Poly1305).
- **Key obfuscation:** shares in config are not plaintext; a grep/dump of the
  config does not show the key. The XOR reassembly happens only in memory when
  locksmith runs.
- **Not** protection against someone who can read both your config and run
  locksmith (or read the memory of your process). An obfuscated key inside a
  machine the attacker controls is recoverable. It stops plaintext keys on
  disk, casual inspection, and plaintext message logs — not a compromised host.
- `gen --shares N` increases the split; with any N-1 shares the secret is
  unrecoverable only by guessing the missing share.
