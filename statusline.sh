#!/usr/bin/env bash
# Evoprompting statusline para Claude Code — muestra DF (dificultad de la tarea)
# y Promt (calidad de tu petición) integrados en la barra nativa, leyendo ~/.claude/evo-score.
# EVO · STATUSLINE: pinta "carpeta  DF N/10  Promt M/10" en la barra de Claude Code, con color por rango (DF alto = rojo; Promt alto = verde). POR QUÉ: Francisco quería la calificación integrada a la UI como los contadores +/− de GitHub, no solo en el chat; la statusLine es el único punto de extensión visual que Claude Code ofrece. FUENTE: docs de statusLine de Claude Code + Francisco 2026-07-02. EFECTIVIDAD: sin medir. CAMBIOS: 2026-12-09 → solo acepta notas 1–10 (antes pintaba "15/10") y corta el nombre de la carpeta también por "\" (antes, con rutas de Windows, mostraba la ruta completa).

input=$(cat 2>/dev/null)
dir=$(printf '%s' "$input" | sed -n 's/.*"current_dir"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n1)
[ -n "$dir" ] || dir=$PWD
# Nombre de la carpeta: corta por "/" y por "\" (rutas de Windows llegan como C:\\Users\\…).
name=$dir
while :; do
  case $name in
    ?*[/\\]) name=${name%[/\\]} ;;
    *) break ;;
  esac
done
name=${name##*[/\\]}
[ -n "$name" ] || name=$dir

score_file="${EVO_SCORE_FILE:-$HOME/.claude/evo-score}"
df=""; pr=""
if [ -f "$score_file" ]; then
  df=$(sed -n 's/^DF=0*\([0-9][0-9]*\).*/\1/p' "$score_file" | head -n1)
  pr=$(sed -n 's/^PROMPT=0*\([0-9][0-9]*\).*/\1/p' "$score_file" | head -n1)
fi

# Solo cuentan notas de 1 a 10; cualquier otra cosa se muestra como "—".
in_range() { case $1 in [1-9]|10) return 0 ;; *) return 1 ;; esac; }

color_df() { if [ "$1" -le 3 ]; then printf '32'; elif [ "$1" -le 6 ]; then printf '33'; else printf '31'; fi; }
color_pr() { if [ "$1" -le 3 ]; then printf '31'; elif [ "$1" -le 6 ]; then printf '33'; else printf '32'; fi; }

# Códigos ANSI ya resueltos: la salida va con %s para que un "\" en el nombre de la carpeta no se interprete.
esc=$(printf '\033')
dim="${esc}[2m"; off="${esc}[0m"; bold="${esc}[1m"
out="${dim}${name}${off}"
if in_range "$df"; then
  out="$out  ${bold}DF ${off}${esc}[$(color_df "$df")m${df}/10${off}"
else
  out="$out  ${dim}DF —${off}"
fi
if in_range "$pr"; then
  out="$out  ${bold}Promt ${off}${esc}[$(color_pr "$pr")m${pr}/10${off}"
else
  out="$out  ${dim}Promt —${off}"
fi
printf '%s' "$out"
