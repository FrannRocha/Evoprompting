#!/usr/bin/env bash
# Evoprompting statusline para Claude Code — muestra DF (dificultad de la tarea)
# y Prompt (calidad de tu petición) integrados en la barra nativa, leyendo ~/.claude/evo-score.
# EVO · STATUSLINE: pinta "carpeta  DF N/10  Prompt M/10" en la barra de Claude Code, con color por rango (DF alto = rojo; Prompt alto = verde). POR QUÉ: Francisco quería la calificación integrada a la UI como los contadores +/− de GitHub, no solo en el chat; la statusLine es el único punto de extensión visual que Claude Code ofrece. FUENTE: docs de statusLine de Claude Code + Francisco 2026-07-02. EFECTIVIDAD: sin medir. CAMBIOS: 2026-12-09 → solo acepta notas 1–10 (antes pintaba "15/10") y corta el nombre de la carpeta también por "\" (antes, con rutas de Windows, mostraba la ruta completa). 2026-12-09(2) → la nota se atenúa (gris, sin color de rango) cuando evo-score tiene más de EVO_SCORE_MAX_AGE_MIN minutos (720 por defecto): el archivo es global y, al abrir otro proyecto, una nota vieja parecía de la tarea actual. 2026-12-09(3) → etiqueta "Promt" → "Prompt": era un typo y no coincidía con la línea "📊 Dificultad · Prompt" del chat. 2026-12-09(4) → lee bien carpetas con comillas o "\" en el nombre (el JSON las escapa y el sed se cortaba en la primera comilla) y usa "cwd" si falta workspace.current_dir.

input=$(cat 2>/dev/null)
# Valor de texto de una clave del JSON, sin jq: respeta las comillas escapadas (\") y decodifica \\ y \".
# (Las dos sustituciones en ese orden son correctas: en JSON válido una "\" decodificada nunca va seguida de comillas.)
json_value() {
  printf '%s' "$input" \
    | sed -n -E 's/.*"'"$1"'"[[:space:]]*:[[:space:]]*"(([^"\\]|\\.)*)".*/\1/p' \
    | head -n1 | sed -e 's/\\\\/\\/g' -e 's/\\"/"/g'
}
dir=$(json_value current_dir)
[ -n "$dir" ] || dir=$(json_value cwd)
[ -n "$dir" ] || dir=$PWD
# Nombre de la carpeta: corta por "/" y por "\" (rutas de Windows: C:\Users\…).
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
max_age="${EVO_SCORE_MAX_AGE_MIN:-720}"  # minutos; pasado eso la nota se muestra atenuada (0 = nunca)
df=""; pr=""; stale=0
if [ -f "$score_file" ]; then
  df=$(sed -n 's/^DF=0*\([0-9][0-9]*\).*/\1/p' "$score_file" | head -n1)
  pr=$(sed -n 's/^PROMPT=0*\([0-9][0-9]*\).*/\1/p' "$score_file" | head -n1)
  # evo-score es uno solo para todos los proyectos: una nota vieja es de otra tarea.
  # find -mmin funciona igual en GNU y BSD (macOS).
  case $max_age in
    ''|0|*[!0-9]*) ;;
    *) [ -n "$(find "$score_file" -mmin +"$max_age" 2>/dev/null)" ] && stale=1 ;;
  esac
fi

# Solo cuentan notas de 1 a 10; cualquier otra cosa se muestra como "—".
in_range() { case $1 in [1-9]|10) return 0 ;; *) return 1 ;; esac; }

color_df() { if [ "$1" -le 3 ]; then printf '32'; elif [ "$1" -le 6 ]; then printf '33'; else printf '31'; fi; }
color_pr() { if [ "$1" -le 3 ]; then printf '31'; elif [ "$1" -le 6 ]; then printf '33'; else printf '32'; fi; }

# Códigos ANSI ya resueltos: la salida va con %s para que un "\" en el nombre de la carpeta no se interprete.
esc=$(printf '\033')
dim="${esc}[2m"; off="${esc}[0m"; bold="${esc}[1m"
out="${dim}${name}${off}"
if [ "$stale" = 1 ]; then
  # Nota vieja: se muestra, pero gris y sin color de rango, para no confundirla con la actual.
  color_df() { printf '2'; }
  color_pr() { printf '2'; }
  bold=$dim
fi
if in_range "$df"; then
  out="$out  ${bold}DF ${off}${esc}[$(color_df "$df")m${df}/10${off}"
else
  out="$out  ${dim}DF —${off}"
fi
if in_range "$pr"; then
  out="$out  ${bold}Prompt ${off}${esc}[$(color_pr "$pr")m${pr}/10${off}"
else
  out="$out  ${dim}Prompt —${off}"
fi
printf '%s' "$out"
