#!/usr/bin/env bash
# Instalador de Evoprompting para Claude Code.
# Uso:  bash install.sh            → instala la skill + la barra integrada (statusline)
#       bash install.sh --siempre  → además, DF/Promt se califican SIEMPRE, en todos tus proyectos
set -e

CLAUDE_DIR="$HOME/.claude"
SKILL_DIR="$CLAUDE_DIR/skills/evoprompting"
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
SETTINGS="$CLAUDE_DIR/settings.json"
# La ruta va entre comillas: un $HOME con espacios (común en Windows) rompería el comando.
STATUS_CMD="bash \"$SKILL_DIR/statusline.sh\""

# Imprime una cadena como literal JSON (escapa barras invertidas y comillas).
json_str() { local s=$1; s=${s//\\/\\\\}; s=${s//\"/\\\"}; printf '"%s"' "$s"; }

BACKUP="$SETTINGS.evoprompting.bak"

# Agrega o actualiza "statusLine" en settings.json sin tocar lo demás, con respaldo previo
# y escritura atómica. Devuelve 0 si escribió, 2 si el archivo no es un objeto JSON válido,
# 3 si no hay python3 ni jq, y 1 ante cualquier otro error.
write_status_line() {
  if command -v python3 >/dev/null 2>&1; then
    python3 - "$SETTINGS" "$STATUS_CMD" "$BACKUP" <<'PY'
import json, os, shutil, sys
path, cmd, backup = sys.argv[1:4]
try:
    with open(path, encoding="utf-8") as f:
        data = json.load(f)
except ValueError:
    sys.exit(2)
if not isinstance(data, dict):
    sys.exit(2)
shutil.copy2(path, backup)
data["statusLine"] = {"type": "command", "command": cmd, "padding": 0}
tmp = path + ".tmp"
with open(tmp, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
os.replace(tmp, path)
PY
  elif command -v jq >/dev/null 2>&1; then
    jq -e 'type == "object"' "$SETTINGS" >/dev/null 2>&1 || return 2
    cp "$SETTINGS" "$BACKUP" || return 1
    jq --arg cmd "$STATUS_CMD" '.statusLine = {type: "command", command: $cmd, padding: 0}' \
      "$SETTINGS" > "$SETTINGS.tmp" || return 1
    mv "$SETTINGS.tmp" "$SETTINGS" || return 1
  else
    return 3
  fi
}

manual_hint() {
  echo "  Agrega a mano dentro de $SETTINGS:"
  echo "  \"statusLine\": { \"type\": \"command\", \"command\": $(json_str "$STATUS_CMD"), \"padding\": 0 }"
}

# Corre write_status_line y explica el resultado. $1 = mensaje de éxito.
apply_status_line() {
  local rc=0
  write_status_line || rc=$?
  case $rc in
    0) echo "$1"
       echo "  Respaldo de tu configuración anterior: $BACKUP" ;;
    2) echo "⚠ $SETTINGS no es un objeto JSON válido (¿una coma de más o un comentario?) — no lo toco."
       manual_hint ;;
    3) echo "⚠ No encontré python3 ni jq para editar $SETTINGS sin riesgo de romperlo."
       manual_hint ;;
    *) echo "⚠ No pude escribir en $SETTINGS."
       manual_hint ;;
  esac
}

mkdir -p "$SKILL_DIR"
if [ "$REPO_DIR" != "$SKILL_DIR" ]; then
  cp "$REPO_DIR/SKILL.md" "$REPO_DIR/statusline.sh" "$SKILL_DIR/"
fi
chmod +x "$SKILL_DIR/statusline.sh"
[ -f "$CLAUDE_DIR/evo-score" ] || printf 'DF=0\nPROMPT=0\n' > "$CLAUDE_DIR/evo-score"
echo "✓ Skill instalada en $SKILL_DIR"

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

if [ "${1:-}" = "--siempre" ]; then
  MEM="$CLAUDE_DIR/CLAUDE.md"
  if grep -q 'Marcador DF/Promt' "$MEM" 2>/dev/null; then
    echo "✓ El marcador DF/Promt permanente ya estaba activo."
  else
    cat >> "$MEM" <<'EOF'

**Marcador DF/Promt siempre activo.** En cada tarea (uses o no la skill evoprompting), califica al terminar: DF = dificultad real de la tarea (1–10) y Promt = qué tan bien planteada estaba la petición (1–10). Sobrescribe `~/.claude/evo-score` con dos líneas: `DF=N` y `PROMPT=M`. Si Promt ≤ 6, sugiere en UNA línea cómo plantear la próxima iteración para que salga mejor.
<!-- EVO · MARCADOR: califica DF/Promt en todo proyecto y alimenta la barra integrada (statusline). POR QUÉ: ayuda a iterar mejor incluso fuera de Evoprompting — ves en la barra qué tan difícil fue la tarea y qué tan bueno fue tu prompt, y recibes el tip de mejora cuando el prompt salió flojo. FUENTE: Francisco 2026-07-02. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->
EOF
    echo "✓ Marcador DF/Promt permanente activado (en $MEM)"
  fi
fi

echo ""
echo "Listo. Reinicia tu sesión de Claude Code para ver /evoprompting y la barra DF/Promt."
