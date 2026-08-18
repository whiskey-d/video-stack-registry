#!/usr/bin/env bash
# verify-stack.sh — what of STACK_REGISTRY.md is actually available on this machine.
# Read-only. Installs nothing. Usage: ./verify-stack.sh [projects-root]
# Scans [projects-root] (default: current directory) for Remotion projects.

export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"
ROOT="${1:-$PWD}"

ok()   { printf '  \033[32m✓\033[0m %-22s %s\n' "$1" "$2"; }
miss() { printf '  \033[31m✗\033[0m %-22s %s\n' "$1" "$2"; }
warn() { printf '  \033[33m!\033[0m %-22s %s\n' "$1" "$2"; }
head_() { printf '\n\033[1m%s\033[0m\n' "$1"; }

bin() { # bin <name> <version-cmd>
  if command -v "$1" >/dev/null 2>&1; then
    ok "$1" "$(eval "$2" 2>&1 | head -1)"
  else
    miss "$1" "not installed"
  fi
}

head_ "Render substrate"
bin node    'node -v'
bin npm     'npm -v'
bin python3 'python3 -V'
bin uv      'uv --version'
bin ffmpeg  'ffmpeg -version | head -1 | cut -d" " -f1-3'
bin ffprobe 'ffprobe -version | head -1 | cut -d" " -f1-3'

head_ "Domain engine CLIs"
bin stockfish 'echo quit | stockfish | head -1'
bin lc0       'lc0 --version'
bin blender   'blender --version | head -1'
bin dot       'dot -V'
bin d2        'd2 --version'

head_ "Machine budget"
case "$(uname)" in
  Darwin)
    avail=$(df -g / 2>/dev/null | awk 'NR==2{print $4}')
    mem=$(( $(sysctl -n hw.memsize 2>/dev/null || echo 0) / 1073741824 ))
    ;;
  *)
    avail=$(df -BG --output=avail / 2>/dev/null | awk 'NR==2{gsub(/G/,"");print $1}')
    mem=$(awk '/MemTotal/{printf "%d", $2/1048576}' /proc/meminfo 2>/dev/null)
    ;;
esac
[ -n "$avail" ] && { [ "$avail" -lt 10 ] && warn "disk free" "${avail}Gi — too tight for Blender/large models" || ok "disk free" "${avail}Gi"; }
[ -n "$mem" ] && [ "$mem" -gt 0 ] && { [ "$mem" -le 8 ] && warn "memory" "${mem}Gi — whisper base.en/small.en only" || ok "memory" "${mem}Gi"; }

head_ "Remotion projects under $ROOT"
found=0
while IFS= read -r pkg; do
  d=$(dirname "$pkg")
  if grep -q '"remotion"' "$pkg" 2>/dev/null; then
    found=1
    v=$(python3 -c "import json;d=json.load(open('$pkg'));print(d.get('dependencies',{}).get('remotion','?'))" 2>/dev/null)
    [ -d "$d/node_modules" ] && state="installed" || state="\033[33mno node_modules\033[0m"
    printf "  • %-46s remotion %-10s %b\n" "${d#"$ROOT"/}" "$v" "$state"
  fi
done < <(find "$ROOT" -maxdepth 4 -name package.json -not -path '*/node_modules/*' 2>/dev/null)
[ "$found" -eq 0 ] && miss "remotion" "no Remotion projects found under $ROOT"

head_ "Python engines (global check — per-project venvs are the recommended home)"
for mod in chess stockfish fastf1 awpy mplsoccer nflreadpy nba_api networkx geopandas ccxt librosa manim; do
  if python3 -c "import $mod" 2>/dev/null; then
    ok "$mod" "global"
  else
    printf '  \033[90m·\033[0m %-22s not in global python — install per-project\n' "$mod"
  fi
done

printf '\n\033[1mNote:\033[0m absence is expected and usually correct. The registry is a map,\n'
printf 'not a manifest — install per project, only what the current video needs.\n'
printf 'See STACK_REGISTRY.md Part 15.\n\n'
