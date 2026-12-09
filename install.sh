#!/usr/bin/env bash
# Instalador de Evoprompting para Claude Code.
# Uso:  bash install.sh                → instala la skill + la barra integrada (statusline)
#       bash install.sh --siempre      → además, DF/Prompt se califican SIEMPRE, en todos tus proyectos
#       bash install.sh --desinstalar  → quita la barra, la regla --siempre y la calificación guardada
#       bash install.sh --help         → muestra esta ayuda
set -e

usage() {
  cat <<'TXT'
Uso: bash install.sh [opción]

  (sin opción)    Instala la skill evoprompting y la barra DF/Prompt en la statusline de Claude Code.
  --siempre       Además, agrega una regla global para calificar DF/Prompt en TODOS tus proyectos.
  --desinstalar   Quita la barra de settings.json, la regla --siempre de ~/.claude/CLAUDE.md
                  y ~/.claude/evo-score. Tu configuración se respalda antes de tocarla.
  -h, --help      Muestra esta ayuda.
TXT
}

SIEMPRE=0
DESINSTALAR=0
for arg in "$@"; do
  case $arg in
    --siempre) SIEMPRE=1 ;;
    --desinstalar|--uninstall) DESINSTALAR=1 ;;
    -h|--help|--ayuda) usage; exit 0 ;;
    *) echo "Opción desconocida: $arg" >&2; usage >&2; exit 2 ;;
  esac
done
if [ "$SIEMPRE" = 1 ] && [ "$DESINSTALAR" = 1 ]; then
  echo "--siempre y --desinstalar no se pueden usar juntas." >&2
  exit 2
fi

CLAUDE_DIR="$HOME/.claude"
SKILL_DIR="$CLAUDE_DIR/skills/evoprompting"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SETTINGS="$CLAUDE_DIR/settings.json"
BACKUP="$SETTINGS.evoprompting.bak"
MEM="$CLAUDE_DIR/CLAUDE.md"
SCORE="$CLAUDE_DIR/evo-score"
# La ruta va entre comillas: un $HOME con espacios (común en Windows) rompería el comando.
STATUS_CMD="bash \"$SKILL_DIR/statusline.sh\""

# Primer Python 3 que de verdad corre. En Windows, "python3" suele ser el acceso directo de la
# Microsoft Store: `command -v` lo encuentra, pero al ejecutarlo falla.
find_python() {
  local candidate
  for candidate in python3 python; do
    if "$candidate" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then
      printf '%s' "$candidate"
      return 0
    fi
  done
  return 1
}
PYTHON="$(find_python || true)"

# Imprime una cadena como literal JSON (escapa barras invertidas y comillas).
json_str() { local s=$1; s=${s//\\/\\\\}; s=${s//\"/\\\"}; printf '"%s"' "$s"; }

# Edita "statusLine" en settings.json sin tocar lo demás, con respaldo previo y escritura atómica.
# $1 = set (agrega o actualiza la de Evoprompting) | unset (la quita, solo si es la de Evoprompting).
# Devuelve 0 si escribió, 2 si el archivo no es un objeto JSON válido, 3 si no hay Python 3 ni jq,
# 4 si en modo unset la statusLine no es la de Evoprompting, y 1 ante cualquier otro error.
edit_status_line() {
  local mode=$1
  if [ -n "$PYTHON" ]; then
    "$PYTHON" - "$mode" "$SETTINGS" "$STATUS_CMD" "$BACKUP" <<'PY'
import json, os, shutil, sys
mode, path, cmd, backup = sys.argv[1:5]
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
except ValueError:
    sys.exit(2)
if not isinstance(data, dict):
    sys.exit(2)
if mode == "set":
    data["statusLine"] = {"type": "command", "command": cmd, "padding": 0}
else:
    line = data.get("statusLine")
    if not (isinstance(line, dict) and "evoprompting/statusline.sh" in str(line.get("command", ""))):
        sys.exit(4)
    del data["statusLine"]
shutil.copy2(path, backup)
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PY
  elif command -v jq >/dev/null 2>&1; then
    jq -e 'type == "object"' "$SETTINGS" >/dev/null 2>&1 || return 2
    if [ "$mode" = set ]; then
      cp "$SETTINGS" "$BACKUP" || return 1
      jq --arg cmd "$STATUS_CMD" '.statusLine = {type: "command", command: $cmd, padding: 0}' \
        "$SETTINGS" > "$SETTINGS.tmp" || return 1
    else
      jq -e '(.statusLine.command? // "") | tostring | contains("evoprompting/statusline.sh")' \
        "$SETTINGS" >/dev/null 2>&1 || return 4
      cp "$SETTINGS" "$BACKUP" || return 1
      jq 'del(.statusLine)' "$SETTINGS" > "$SETTINGS.tmp" || return 1
    fi
    mv "$SETTINGS.tmp" "$SETTINGS" || return 1
  else
    return 3
  fi
}

manual_hint() {
  echo "  Agrega a mano dentro de $SETTINGS:"
  echo "  \"statusLine\": { \"type\": \"command\", \"command\": $(json_str "$STATUS_CMD"), \"padding\": 0 }"
}

# Agrega o actualiza la statusLine y explica el resultado. $1 = mensaje de éxito.
apply_status_line() {
  local rc=0
  edit_status_line set || rc=$?
  case $rc in
    0) echo "$1"
       echo "  Respaldo de tu configuración anterior: $BACKUP" ;;
    2) echo "⚠ $SETTINGS no es un objeto JSON válido (¿una coma de más o un comentario?) — no lo toco."
       manual_hint ;;
    3) echo "⚠ No encontré Python 3 ni jq para editar $SETTINGS sin riesgo de romperlo."
       manual_hint ;;
    *) echo "⚠ No pude escribir en $SETTINGS."
       manual_hint ;;
  esac
}

install_skill() {
  mkdir -p "$SKILL_DIR"
  if [ "$REPO_DIR" != "$SKILL_DIR" ]; then
    cp "$REPO_DIR/SKILL.md" "$REPO_DIR/statusline.sh" "$SKILL_DIR/"
    mkdir -p "$SKILL_DIR/tools" "$SKILL_DIR/hooks"
    cp "$REPO_DIR/tools/evo_lint.py" "$SKILL_DIR/tools/"
    cp "$REPO_DIR/hooks/pre-commit" "$SKILL_DIR/hooks/"
  fi
  chmod +x "$SKILL_DIR/statusline.sh"
  [ -f "$SCORE" ] || printf 'DF=0\nPROMPT=0\n' > "$SCORE"
  echo "✓ Skill instalada en $SKILL_DIR"
}

install_status_line() {
  # Un settings.json vacío (o solo espacios) se trata como inexistente.
  if [ -f "$SETTINGS" ] && ! grep -q '[^[:space:]]' "$SETTINGS"; then
    rm -f "$SETTINGS"
  fi

  if [ -f "$SETTINGS" ] && grep -q '"statusLine"' "$SETTINGS"; then
    if grep -qF "$(json_str "$STATUS_CMD")" "$SETTINGS"; then
      echo "✓ La barra integrada ya estaba configurada."
    elif grep -q 'evoprompting/statusline.sh' "$SETTINGS"; then
      # Instalación previa con la ruta sin comillas: se actualiza al formato seguro.
      apply_status_line "✓ Barra integrada actualizada en $SETTINGS (ruta entre comillas)"
    else
      echo "⚠ Ya tienes otra statusLine en $SETTINGS — no la piso."
      echo "  Para usar la de Evoprompting, cambia su \"command\" a: $(json_str "$STATUS_CMD")"
    fi
  elif [ -f "$SETTINGS" ]; then
    apply_status_line "✓ Barra integrada configurada en $SETTINGS"
  else
    mkdir -p "$CLAUDE_DIR"
    printf '{\n  "statusLine": {\n    "type": "command",\n    "command": %s,\n    "padding": 0\n  }\n}\n' "$(json_str "$STATUS_CMD")" > "$SETTINGS"
    echo "✓ Barra integrada configurada en $SETTINGS (archivo nuevo)"
  fi
}

# Quita la regla --siempre (y su comentario EVO y la línea en blanco previa) de CLAUDE.md, con
# respaldo. Reconoce también la versión vieja de la regla, que decía "Promt".
remove_siempre_rule() {
  cp "$MEM" "$MEM.evoprompting.bak"
  awk '
    { line[NR] = $0 }
    END {
      for (i = 1; i <= NR; i++) {
        if (line[i] !~ /^\*\*Marcador DF\/Promp?t siempre activo\.\*\*/) continue
        skip[i] = 1
        if (i < NR && line[i + 1] ~ /^<!-- EVO · MARCADOR/) skip[i + 1] = 1
        if (i > 1 && line[i - 1] == "") skip[i - 1] = 1
      }
      for (i = 1; i <= NR; i++) if (!skip[i]) print line[i]
    }
  ' "$MEM.evoprompting.bak" > "$MEM.tmp" && mv "$MEM.tmp" "$MEM"
}

install_siempre() {
  if grep -q 'Marcador DF/Prompt siempre activo' "$MEM" 2>/dev/null; then
    echo "✓ El marcador DF/Prompt permanente ya estaba activo."
    return
  fi
  local verb="activado"
  if grep -q 'Marcador DF/Promt siempre activo' "$MEM" 2>/dev/null; then
    remove_siempre_rule  # regla de una versión anterior: se reemplaza por la actual
    verb="actualizado"
  fi
  cat >> "$MEM" <<'EOF'

**Marcador DF/Prompt siempre activo.** En cada tarea (uses o no la skill evoprompting), califica al terminar: DF = dificultad real de la tarea (1–10) y Prompt = qué tan bien planteada estaba la petición (1–10). Sobrescribe `~/.claude/evo-score` con dos líneas: `DF=N` y `PROMPT=M`. Si Prompt ≤ 6, sugiere en UNA línea cómo plantear la próxima iteración para que salga mejor.
<!-- EVO · MARCADOR: califica DF/Prompt en todo proyecto y alimenta la barra integrada (statusline). POR QUÉ: ayuda a iterar mejor incluso fuera de Evoprompting — ves en la barra qué tan difícil fue la tarea y qué tan bueno fue tu prompt, y recibes el tip de mejora cuando el prompt salió flojo. FUENTE: Francisco 2026-07-02. EFECTIVIDAD: sin medir. CAMBIOS: 2026-12-09 → "Promt" → "Prompt", la misma palabra que usa la línea de calificación del chat. -->
EOF
  echo "✓ Marcador DF/Prompt permanente $verb (en $MEM)"
}

uninstall() {
  local rc=0
  if [ -f "$SETTINGS" ] && grep -q 'evoprompting/statusline.sh' "$SETTINGS"; then
    edit_status_line unset || rc=$?
    case $rc in
      0) echo "✓ Barra quitada de $SETTINGS (respaldo: $BACKUP)" ;;
      2) echo "⚠ $SETTINGS no es un objeto JSON válido — quita a mano la entrada \"statusLine\"." ;;
      3) echo "⚠ No encontré Python 3 ni jq — quita a mano la entrada \"statusLine\" de $SETTINGS." ;;
      4) echo "✓ La statusLine de $SETTINGS no es la de Evoprompting; no la toco." ;;
      *) echo "⚠ No pude escribir en $SETTINGS — quita a mano la entrada \"statusLine\"." ;;
    esac
  else
    echo "✓ La barra de Evoprompting no estaba configurada."
  fi

  if grep -qE 'Marcador DF/Promp?t siempre activo' "$MEM" 2>/dev/null; then
    remove_siempre_rule
    echo "✓ Regla --siempre quitada de $MEM (respaldo: $MEM.evoprompting.bak)"
  fi

  if [ -f "$SCORE" ]; then
    rm -f "$SCORE"
    echo "✓ Calificación guardada ($SCORE) borrada"
  fi

  if [ "$REPO_DIR" != "$SKILL_DIR" ] && [ -d "$SKILL_DIR" ]; then
    rm -f "$SKILL_DIR/SKILL.md" "$SKILL_DIR/statusline.sh" "$SKILL_DIR/tools/evo_lint.py" \
      "$SKILL_DIR/hooks/pre-commit"
    rmdir "$SKILL_DIR/tools" "$SKILL_DIR/hooks" 2>/dev/null || true
    rmdir "$SKILL_DIR" 2>/dev/null || true
    echo "✓ Archivos de la skill quitados de $SKILL_DIR"
  elif [ -d "$SKILL_DIR" ]; then
    echo "  La carpeta de la skill ($SKILL_DIR) es tu clon del repo; bórrala tú si ya no la quieres."
  fi

  echo ""
  echo "Listo. Reinicia tu sesión de Claude Code."
}

if [ "$DESINSTALAR" = 1 ]; then
  uninstall
  exit 0
fi

install_skill
install_status_line
if [ "$SIEMPRE" = 1 ]; then
  install_siempre
fi

echo ""
echo "Listo. Reinicia tu sesión de Claude Code para ver /evoprompting y la barra DF/Prompt."
