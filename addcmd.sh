#!/usr/bin/env bash
# addcmd.sh — install any script onto your PATH under its simple name.
#   addcmd.sh script.sh script.py …   → ~/.local/bin/script  (symlinks)
#   addcmd.sh -r name                 → remove an installed command
#   addcmd.sh -l                      → list installed commands
#   addcmd.sh -c script.sh            → copy instead of symlink
#   addcmd.sh -h                      → this help
set -u

BIN="${ADDCMD_BIN:-$HOME/.local/bin}"
COPY=0
USAGE=$(sed -n '2,8p' "$0")

simple_name() {  # script.sh -> script ; script.tar.gz -> script.tar ; .rcx -> .rcx
  local b; b=$(basename -- "$1")
  case "$b" in
    .*) printf '%s' "$b" ;;               # dotfile: keep as-is
    *.*) printf '%s' "${b%.*}" ;;         # strip last extension
    *) printf '%s' "$b" ;;
  esac
}

ensure_bin() {
  mkdir -p "$BIN" || { echo "cannot create $BIN" >&2; exit 1; }
  case ":$PATH:" in
    *":$BIN:"*) : ;;
    *)
      echo "export PATH=\"$BIN:\$PATH\"" >> "$HOME/.bashrc"
      echo "note: added $BIN to ~/.bashrc — run \`exec bash -l\` (or open a new shell) to pick it up"
      ;;
  esac
}

do_install() {
  local target copy="${COPY:-0}"
  for target in "$@"; do
    [ -e "$target" ] || { echo "not found: $target" >&2; continue; }
    [ -f "$target" ] || { echo "not a file: $target" >&2; continue; }
    local name; name=$(simple_name "$target")
    [ -n "$name" ] || { echo "no usable name for $target" >&2; continue; }
    chmod +x "$target" 2>/dev/null || true
    local dest="$BIN/$name"
    if [ -e "$dest" ] || [ -L "$dest" ]; then
      rm -f "$dest"
    fi
    if [ "$copy" = 1 ]; then
      cp "$target" "$dest" && echo "installed (copy): $dest"
    else
      ln -s "$(readlink -f "$target")" "$dest" && echo "installed (link): $dest → $target"
    fi
  done
}

case "${1:-}" in
  -h|--help) printf '%s\n' "$USAGE"; exit 0 ;;
  -l|--ls)   ls -l "$BIN" 2>/dev/null || echo "(nothing installed in $BIN)" ;;
  -r|--rm)   shift; for n in "$@"; do rm -f "$BIN/$n" && echo "removed: $BIN/$n"; done ;;
  -c|--copy) shift; COPY=1; ensure_bin; do_install "$@" ;;
  "")        printf '%s\n' "$USAGE"; exit 2 ;;
  *)         ensure_bin; do_install "$@" ;;
esac