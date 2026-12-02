#!/usr/bin/env bash
# Render an HTML diagram to PNG so the agent can look at it.
# Preferred: moli (headless renderer). Fallback: headless Chrome/Chromium.
# Usage: render.sh <diagram.html> [out.png] [width] [height]
set -euo pipefail
in="${1:?usage: render.sh <diagram.html> [out.png] [width] [height]}"
out="${2:-${TMPDIR:-/tmp}/system-visualizer-render.png}"
w="${3:-1900}"; h="${4:-1250}"

moli_render=""
for c in "$HOME/.agents/skills/moli/scripts/render.mjs" \
         "$HOME/.claude/skills/moli/scripts/render.mjs" \
         "$HOME/.codex/skills/moli/scripts/render.mjs"; do
  [ -f "$c" ] && { moli_render="$c"; break; }
done
if [ -n "$moli_render" ] && command -v node >/dev/null 2>&1; then
  exec node "$moli_render" "$in" "$out" --width "$w" --height "$h"
fi

# Fallback: headless Chrome / Chromium.
chrome=""
for c in "${CHROME:-}" \
         "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
         "/Applications/Chromium.app/Contents/MacOS/Chromium" \
         google-chrome google-chrome-stable chromium chromium-browser; do
  [ -z "$c" ] && continue
  if [ -x "$c" ] || command -v "$c" >/dev/null 2>&1; then chrome="$c"; break; fi
done
[ -n "$chrome" ] || { echo "render.sh: neither moli nor Chrome/Chromium found (set CHROME=/path/to/chrome)" >&2; exit 1; }

abs="$(cd "$(dirname "$in")" && pwd)/$(basename "$in")"
"$chrome" --headless=new --disable-gpu --hide-scrollbars --virtual-time-budget=3000 \
  --window-size="$w,$h" --screenshot="$out" "file://$abs" >/dev/null 2>&1
[ -s "$out" ] || { echo "render.sh: Chrome produced no screenshot" >&2; exit 1; }
echo "$out"
