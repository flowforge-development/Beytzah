#!/usr/bin/env python3
"""decay — exponential decay accumulator (leaky integrator) over an event log.

Each event decays every known channel by that channel's factor, then adds the
outcome to the event's channels and the overall channel:

    pass_w[c] <- lambda[c] * pass_w[c]
    fail_w[c] <- lambda[c] * fail_w[c]
    offset[c] = pass_w[c] - fail_w[c]

Mass itself is not normalized away; older evidence is multiplied down in
proportion to how much of it there is. The raw event log stays untouched;
replaying the log gives the current decayed state.

CLI input (auto-detected; blank lines and # comments skipped):
  gymlab TSV   timestamp<TAB>task<TAB>pass|fail<TAB>tags_csv
  generic TSV  channels_csv<TAB>outcome
  JSON line    {"channels": ["a","b"], "outcome": "pass"}
  outcome      pass/fail, win/loss, true/false, yes/no, +1/-1, or a number
  outcome 0    a decay tick (decays every channel, adds nothing)

Library use:
  from decay import replay
  state = replay([(["alpha", "beta"], 1.0), (["alpha"], -1.0)])
"""
from __future__ import annotations

import argparse
import json
import sys
from collections import OrderedDict

DEFAULT_DECAY = 0.9
OVERALL = "(all)"
PASS_WORDS = {"pass", "win", "true", "yes", "ok", "+1", "1", "+"}
FAIL_WORDS = {"fail", "loss", "false", "no", "bad", "-1", "-"}


def parse_outcome(value) -> float:
    if isinstance(value, (int, float)):
        return float(value)
    text = str(value).strip().lower()
    if text in PASS_WORDS:
        return 1.0
    if text in FAIL_WORDS:
        return -1.0
    return float(text)


def _split_channels(value):
    if value is None:
        return []
    if isinstance(value, str):
        return [c.strip() for c in value.split(",") if c.strip()]
    return [str(c).strip() for c in value if str(c).strip()]


def parse_event_line(raw: str, lineno: int = 0, gymlab: bool = False):
    line = raw.rstrip("\r\n")
    if not line.strip() or line.lstrip().startswith("#"):
        return None
    try:
        if line.lstrip().startswith("{"):
            obj = json.loads(line)
            channels = _split_channels(obj.get("channels", obj.get("tags", [])))
            outcome = parse_outcome(obj.get("outcome", obj.get("result", 0)))
            if "weight" in obj:
                outcome *= float(obj["weight"])
            return channels, outcome
        parts = line.split("\t")
        looks_gymlab = (
            len(parts) >= 3
            and parts[2].strip().lower() in
            ("pass", "fail", "win", "loss", "true", "false", "yes", "no")
        )
        if gymlab or looks_gymlab:
            if len(parts) < 3:
                raise ValueError("gymlab row needs at least 3 columns")
            outcome = parse_outcome(parts[2])
            tags = _split_channels(parts[3]) if len(parts) >= 4 else []
            channels = [t if t.startswith("#") else "#" + t for t in tags]
            return channels, outcome
        if len(parts) == 1:
            parts = line.split()
        if len(parts) < 2:
            raise ValueError("need channels<TAB>outcome")
        channels = _split_channels(parts[0])
        outcome = parse_outcome(parts[1])
        return channels, outcome
    except Exception as exc:  # noqa: BLE001
        where = f"line {lineno}: " if lineno else ""
        raise ValueError(f"{where}{exc}") from exc


def iter_events(lines, gymlab: bool = False):
    for lineno, raw in enumerate(lines, 1):
        parsed = parse_event_line(raw, lineno, gymlab)
        if parsed is not None:
            yield parsed


def replay(events, decay: float = DEFAULT_DECAY, channel_decay=None):
    """Replay (channels, outcome) events into decayed per-channel state.

    Returns {"events": int, "decay": float, "channels": OrderedDict}.
    Each channel state has offset, pass, fail (decayed weights) and raw_pass,
    raw_fail counts. outcome > 0 adds to pass; outcome < 0 adds |outcome| to
    fail; outcome == 0 is a pure decay tick.
    """
    if not (0 < decay <= 1):
        raise ValueError("decay must satisfy 0 < decay <= 1")
    overrides = {}
    for name, value in (channel_decay or {}).items():
        if not (0 < value <= 1):
            raise ValueError(f"decay for {name} must satisfy 0 < decay <= 1")
        overrides[name] = float(value)

    states = OrderedDict()
    states[OVERALL] = {"pass": 0.0, "fail": 0.0, "raw_pass": 0, "raw_fail": 0}
    n_events = 0

    for channels, outcome in events:
        outcome = float(outcome)
        n_events += 1
        for name, state in states.items():
            lam = overrides.get(name, decay)
            state["pass"] *= lam
            state["fail"] *= lam
        targets = {OVERALL}
        for channel in channels or []:
            channel = str(channel).strip()
            if channel and channel != OVERALL:
                targets.add(channel)
        for name in targets:
            if name not in states:
                states[name] = {"pass": 0.0, "fail": 0.0,
                                "raw_pass": 0, "raw_fail": 0}
            state = states[name]
            if outcome > 0:
                state["pass"] += outcome
                state["raw_pass"] += 1
            elif outcome < 0:
                state["fail"] += -outcome
                state["raw_fail"] += 1

    for state in states.values():
        state["offset"] = state["pass"] - state["fail"]
    return {"events": n_events, "decay": float(decay), "channels": states}


def ordered_channels(result):
    channels = result["channels"]
    rest = [name for name in channels if name != OVERALL]
    rest.sort(key=lambda n: (-channels[n]["offset"], n))
    return [OVERALL] + rest


def format_text(result, nd: int = 3):
    channels = result["channels"]
    rows = []
    for name in ordered_channels(result):
        st = channels[name]
        rows.append((
            name,
            f"{st['offset']:+.{nd}f}",
            f"{st['pass']:.{nd}f}",
            f"{st['fail']:.{nd}f}",
            f"{st['raw_pass']}/{st['raw_fail']}",
        ))
    header = ("channel", "offset", "w_pass", "w_fail", "raw p/f")
    widths = [len(h) for h in header]
    for row in rows:
        for i, cell in enumerate(row):
            widths[i] = max(widths[i], len(cell))
    out = [f"decay {result['decay']:.3f} · events {result['events']}"]
    fmt = "  " + "  ".join(f"{{:<{w}}}" for w in widths)
    out.append(fmt.format(*header))
    for row in rows:
        out.append(fmt.format(*row))
    return "\n".join(out) + "\n"


def format_tsv(result, nd: int = 6, header: bool = False):
    channels = result["channels"]
    lines = []
    if header:
        lines.append("channel\toffset\tpass\tfail\traw_pass\traw_fail")
    for name in ordered_channels(result):
        st = channels[name]
        lines.append("\t".join([
            name,
            f"{st['offset']:.{nd}f}",
            f"{st['pass']:.{nd}f}",
            f"{st['fail']:.{nd}f}",
            str(st["raw_pass"]),
            str(st["raw_fail"]),
        ]))
    return "\n".join(lines) + "\n"


def format_json(result):
    channels = {}
    for name in ordered_channels(result):
        st = result["channels"][name]
        channels[name] = {
            "offset": st["offset"],
            "pass": st["pass"],
            "fail": st["fail"],
            "raw_pass": st["raw_pass"],
            "raw_fail": st["raw_fail"],
        }
    return json.dumps({
        "decay": result["decay"],
        "events": result["events"],
        "channels": channels,
    }, indent=2, ensure_ascii=False) + "\n"


def parse_channel_decay(values):
    out = {}
    for item in values or []:
        if "=" not in item:
            raise ValueError(f"--channel-decay wants NAME=VALUE, got {item!r}")
        name, value = item.rsplit("=", 1)
        name = name.strip()
        if not name:
            raise ValueError("--channel-decay name is empty")
        out[name] = float(value)
    return out


def main(argv=None):
    parser = argparse.ArgumentParser(
        prog="decay",
        description="Exponential decay accumulator (leaky integrator) over an event log.",
        epilog=(
            "Each event decays all known channels by --decay, then adds pass/fail "
            "to its channels and (all). The raw log is never rewritten."
        ),
    )
    parser.add_argument("files", nargs="*", metavar="FILE",
                        help="event log file(s); default or '-' is stdin")
    parser.add_argument("--decay", type=float, default=DEFAULT_DECAY,
                        help="decay factor per event step, 0<x<=1 (default 0.9)")
    parser.add_argument("--channel-decay", action="append", default=[],
                        metavar="NAME=X", help="per-channel decay override (repeatable)")
    parser.add_argument("--gymlab", action="store_true",
                        help="force gymlab TSV input (timestamp, task, result, tags)")
    parser.add_argument("--format", choices=("text", "tsv", "json", "value"),
                        default="text", help="output format (default text)")
    parser.add_argument("--channel", default=OVERALL,
                        help="channel for --format value (default (all))")
    parser.add_argument("--header", action="store_true",
                        help="include header for --format tsv")
    parser.add_argument("--round", dest="nd", type=int, default=3,
                        help="decimal places for text/value (default 3)")
    args = parser.parse_args(argv)

    try:
        overrides = parse_channel_decay(args.channel_decay)
        if args.files:
            lines = []
            for path in args.files:
                if path == "-":
                    lines.extend(sys.stdin.read().splitlines(True))
                else:
                    with open(path, "r", encoding="utf-8") as fh:
                        lines.extend(fh.readlines())
        else:
            lines = sys.stdin.read().splitlines(True)
        events = iter_events(lines, gymlab=args.gymlab)
        result = replay(events, decay=args.decay, channel_decay=overrides)
    except (OSError, ValueError) as exc:
        print(f"decay: {exc}", file=sys.stderr)
        return 2

    if args.format == "value":
        st = result["channels"].get(args.channel)
        value = st["offset"] if st else 0.0
        sys.stdout.write(f"{value:.{args.nd}f}\n")
    elif args.format == "tsv":
        sys.stdout.write(format_tsv(result, nd=args.nd, header=args.header))
    elif args.format == "json":
        sys.stdout.write(format_json(result))
    else:
        sys.stdout.write(format_text(result, nd=args.nd))
    return 0


if __name__ == "__main__":
    sys.exit(main())
