#!/bin/bash
# Switch Ghostty's animated background.
#   switch-shader.sh [next|prev|list|<name>]     (name = file in shaders/, with or without .glsl)
# Ghostty loads $ACTIVE; this script overwrites it in place with the chosen shader,
# which Ghostty hot-reloads (no config reload needed).
SHADERS="$HOME/.config/ghostty/shaders"
STATE_DIR="$HOME/.cache/ghostty-shader"
ACTIVE="$STATE_DIR/active.glsl"
STATE="$STATE_DIR/current"
mkdir -p "$STATE_DIR"

names=()
for f in "$SHADERS"/*.glsl; do names+=("$(basename "$f" .glsl)"); done
[ ${#names[@]} -gt 0 ] || { echo "no shaders in $SHADERS" >&2; exit 1; }

cur="$(cat "$STATE" 2>/dev/null)"
idx=-1
for i in "${!names[@]}"; do [ "${names[$i]}" = "$cur" ] && idx=$i; done

# shuffle: pick a random PALETTE for the active shader (only works for shaders with a "#define PALETTE N" line)
if [ "${1:-}" = "shuffle" ]; then
  grep -q '^#define PALETTE ' "$ACTIVE" 2>/dev/null || exit 0
  old="$(sed -n 's/^#define PALETTE \([0-9]*\).*/\1/p' "$ACTIVE" | head -1)"
  n="$old"
  while [ "$n" = "$old" ]; do n=$(( RANDOM % 5 )); done
  tmp="$(mktemp)"
  sed "s/^#define PALETTE [0-9]*/#define PALETTE $n/" "$ACTIVE" > "$tmp"
  cat "$tmp" > "$ACTIVE"; rm -f "$tmp"   # in place so Ghostty's file watcher sees it
  echo "palette: $n"
  exit 0
fi

case "${1:-next}" in
  list) for n in "${names[@]}"; do [ "$n" = "$cur" ] && echo "* $n" || echo "  $n"; done; exit 0 ;;
  next) new="${names[$(( (idx + 1) % ${#names[@]} ))]}" ;;
  prev) new="${names[$(( (idx - 1 + ${#names[@]}) % ${#names[@]} ))]}" ;;
  *)    new="${1%.glsl}"; [ -f "$SHADERS/$new.glsl" ] || { echo "unknown shader: $new" >&2; exit 1; } ;;
esac

cat "$SHADERS/$new.glsl" > "$ACTIVE"   # in place, so the file watcher sees a modification
echo "$new" > "$STATE"
echo "shader: $new"
