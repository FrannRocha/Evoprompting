#!/usr/bin/env bash
# Pruebas de install.sh en un $HOME desechable con espacios y acento.
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

install() { HOME="$TEST_HOME" bash "$REPO/install.sh" "$@" 2>&1; }
settings() { cat "$TEST_HOME/.claude/settings.json"; }
status_cmd() {
  "$PY" -c 'import json,sys; print(json.load(open(sys.argv[1]))["statusLine"]["command"])' \
    "$TEST_HOME/.claude/settings.json"
}

# PATH reducido sin Python (y opcionalmente sin jq) para probar las alternativas. En Git Bash
# (Windows) los enlaces se copian sin sus DLL y bash no arranca, así que ahí no aplica.
fake_path() {  # $1 = carpeta, resto = comandos
  local dir=$1; shift
  mkdir -p "$dir"
  for cmd in "$@"; do ln -sf "$(command -v "$cmd")" "$dir/$cmd"; done
}
if [ "$IS_WINDOWS" = 0 ]; then
  BASE_CMDS="bash mkdir cp chmod printf grep cat dirname pwd mv rm rmdir sed awk head"
  # shellcheck disable=SC2086
  fake_path "$WORK/nopy" $BASE_CMDS jq
  # shellcheck disable=SC2086
  fake_path "$WORK/notool" $BASE_CMDS
  # Como el acceso directo de la Microsoft Store: "python3" existe pero falla al ejecutarse.
  # shellcheck disable=SC2086
  fake_path "$WORK/stub" $BASE_CMDS jq
  printf '#!/bin/sh\nexit 9009\n' > "$WORK/stub/python3"
  chmod +x "$WORK/stub/python3"
fi

echo "install.sh"

new_home
rmdir "$TEST_HOME/.claude"
out=$(install)
assert_contains "instalación nueva crea settings.json" "archivo nuevo" "$out"
cmd=$(status_cmd)
assert_eq "comando con la ruta entre comillas" "bash \"$TEST_HOME/.claude/skills/evoprompting/statusline.sh\"" "$cmd"
bar=$(printf '{"workspace":{"current_dir":"/x/proj"}}' | HOME="$TEST_HOME" bash -c "$cmd" | strip_ansi)
assert_eq "el comando instalado corre con espacios en la ruta" "proj  DF —  Prompt —" "$bar"
assert_eq "copia el validador" "yes" "$([ -f "$TEST_HOME/.claude/skills/evoprompting/tools/evo_lint.py" ] && echo yes)"
assert_eq "copia el hook de pre-commit" "yes" "$([ -x "$TEST_HOME/.claude/skills/evoprompting/hooks/pre-commit" ] && echo yes)"
assert_contains "reinstalar no duplica" "ya estaba configurada" "$(install)"

new_home
echo '{"model":"opus","permissions":{"allow":["Bash(ls)"]}}' > "$TEST_HOME/.claude/settings.json"
out=$(install)
assert_contains "settings.json existente: configura" "Barra integrada configurada" "$out"
assert_contains "conserva las claves previas" '"model": "opus"' "$(settings)"
assert_contains "deja respaldo" '"model":"opus"' "$(cat "$TEST_HOME/.claude/settings.json.evoprompting.bak")"

new_home
printf '{"statusLine":{"type":"command","command":"bash %s/.claude/skills/evoprompting/statusline.sh","padding":0}}' \
  "$TEST_HOME" > "$TEST_HOME/.claude/settings.json"
assert_contains "actualiza una instalación vieja sin comillas" "ruta entre comillas" "$(install)"
assert_eq "…y queda con comillas" "bash \"$TEST_HOME/.claude/skills/evoprompting/statusline.sh\"" "$(status_cmd)"

new_home
echo '{"statusLine":{"type":"command","command":"echo hola"}}' > "$TEST_HOME/.claude/settings.json"
assert_contains "no pisa otra statusLine" "no la piso" "$(install)"
assert_contains "…y la deja igual" "echo hola" "$(settings)"

new_home
echo '{"a":1,}' > "$TEST_HOME/.claude/settings.json"
out=$(install)
assert_contains "JSON inválido: lo explica" "no es un objeto JSON válido" "$out"
assert_not_contains "JSON inválido: sin traceback" "Traceback" "$out"
assert_eq "JSON inválido: no lo toca" '{"a":1,}' "$(settings)"

new_home
printf '  \n' > "$TEST_HOME/.claude/settings.json"
assert_contains "settings.json vacío se trata como nuevo" "archivo nuevo" "$(install)"

if [ "$IS_WINDOWS" = 0 ]; then
  new_home
  echo '{"model":"opus"}' > "$TEST_HOME/.claude/settings.json"
  out=$(HOME="$TEST_HOME" PATH="$WORK/nopy" "$WORK/nopy/bash" "$REPO/install.sh" 2>&1)
  assert_contains "sin Python usa jq" "Barra integrada configurada" "$out"
  assert_contains "…conservando las claves" '"model": "opus"' "$(settings)"

  new_home
  echo '{"model":"opus"}' > "$TEST_HOME/.claude/settings.json"
  out=$(HOME="$TEST_HOME" PATH="$WORK/stub" "$WORK/stub/bash" "$REPO/install.sh" 2>&1)
  assert_contains "python3 roto (acceso de la Store) → usa jq" "Barra integrada configurada" "$out"

  new_home
  echo '{"model":"opus"}' > "$TEST_HOME/.claude/settings.json"
  out=$(HOME="$TEST_HOME" PATH="$WORK/notool" "$WORK/notool/bash" "$REPO/install.sh" 2>&1)
  assert_contains "sin Python ni jq: instrucciones manuales" "Agrega a mano" "$out"
else
  skip "alternativas sin Python / sin jq" "PATH reducido no aplica en Git Bash"
fi

out=$(bash "$REPO/install.sh" --help)
assert_contains "--help" "--desinstalar" "$out"
bash "$REPO/install.sh" --inventada >/dev/null 2>&1
assert_eq "opción desconocida → código 2" "2" "$?"
bash "$REPO/install.sh" --siempre --desinstalar >/dev/null 2>&1
assert_eq "--siempre con --desinstalar → código 2" "2" "$?"

new_home
printf '# Mis reglas\n\nUsa español.\n' > "$TEST_HOME/.claude/CLAUDE.md"
echo '{"model":"opus"}' > "$TEST_HOME/.claude/settings.json"
install --siempre >/dev/null
assert_contains "--siempre agrega la regla" "Marcador DF/Prompt siempre activo" "$(cat "$TEST_HOME/.claude/CLAUDE.md")"
install --siempre >/dev/null
assert_eq "--siempre no la duplica" "1" "$(grep -c 'Marcador DF/Prompt siempre activo' "$TEST_HOME/.claude/CLAUDE.md")"
out=$(install --desinstalar)
assert_contains "desinstalar quita la barra" "Barra quitada" "$out"
assert_eq "…y deja el resto de settings.json" '{"model":"opus"}' "$("$PY" -c 'import json,sys; print(json.dumps(json.load(open(sys.argv[1])), separators=(",",":")))' "$TEST_HOME/.claude/settings.json")"
assert_eq "…y CLAUDE.md queda como estaba" "$(printf '# Mis reglas\n\nUsa español.')" "$(cat "$TEST_HOME/.claude/CLAUDE.md")"
assert_eq "…y borra evo-score" "no" "$([ -f "$TEST_HOME/.claude/evo-score" ] && echo si || echo no)"
assert_eq "…y la carpeta copiada de la skill" "no" "$([ -d "$TEST_HOME/.claude/skills/evoprompting" ] && echo si || echo no)"
assert_contains "desinstalar dos veces no falla" "no estaba configurada" "$(install --desinstalar)"

new_home
echo '{"statusLine":{"type":"command","command":"echo hola"}}' > "$TEST_HOME/.claude/settings.json"
install --desinstalar >/dev/null
assert_contains "desinstalar no toca una statusLine ajena" "echo hola" "$(settings)"

# Regla --siempre de una versión anterior (decía "Promt"): se migra y también se desinstala.
OLD_RULE='**Marcador DF/Promt siempre activo.** En cada tarea califica DF/Promt.
<!-- EVO · MARCADOR: califica DF/Promt. POR QUÉ: x. FUENTE: y. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->'
new_home
printf '# Mis reglas\n\n%s\n' "$OLD_RULE" > "$TEST_HOME/.claude/CLAUDE.md"
out=$(install --siempre)
assert_contains "regla vieja (Promt) → se actualiza" "permanente actualizado" "$out"
mem=$(cat "$TEST_HOME/.claude/CLAUDE.md")
assert_not_contains "…sin rastro de la vieja" "DF/Promt siempre" "$mem"
assert_eq "…y queda una sola regla" "1" "$(grep -c 'Marcador DF/Prompt siempre activo' "$TEST_HOME/.claude/CLAUDE.md")"
assert_contains "…conservando el resto" "# Mis reglas" "$mem"
new_home
printf '# Mis reglas\n\n%s\n' "$OLD_RULE" > "$TEST_HOME/.claude/CLAUDE.md"
install --desinstalar >/dev/null
assert_eq "desinstalar quita también la regla vieja" "# Mis reglas" "$(cat "$TEST_HOME/.claude/CLAUDE.md")"

finish
