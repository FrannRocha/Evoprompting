#!/usr/bin/env bash
# Pruebas del hook hooks/pre-commit en un repo git desechable.
# evo-lint: ignore-file — contiene comentarios EVO rotos a propósito.
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

echo "hooks/pre-commit"
if ! command -v git >/dev/null 2>&1; then
  echo "  (sin git: se saltan)"
  finish
  exit $?
fi

proj="$WORK/proyecto con espacios"
mkdir -p "$proj"
git -C "$proj" init -q
cp "$REPO/hooks/pre-commit" "$proj/.git/hooks/pre-commit"
chmod +x "$proj/.git/hooks/pre-commit"
commit() {  # $1 = mensaje; usa el validador del repo vía EVO_LINT
  (cd "$proj" && EVO_LINT="$REPO/tools/evo_lint.py" HOME="$WORK" \
    git -c user.name=Prueba -c user.email=prueba@example.com commit -q -m "$1" 2>&1)
}

printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/prompt bueno.md"
git -C "$proj" add "prompt bueno.md"
commit "bueno" >/dev/null
assert_eq "un EVO válido se commitea" "0" "$?"

printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/prompt malo.md"
printf '%s\n' '<!-- EVO · DISEÑO: paleta. POR QUÉ: contraste. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/diseno.md"
git -C "$proj" add "prompt malo.md" diseno.md
out=$(commit "malo")
code=$?
assert_eq "un EVO roto bloquea el commit" "1" "$code"
assert_contains "…y dice qué falta" "falta el campo FUENTE" "$out"
assert_contains "…y cómo saltarlo" "--no-verify" "$out"

assert_contains "…con la ruta del proyecto, no la temporal" "prompt malo.md:1: error" "$out"
assert_contains "…con los acentos en UTF-8 (también en Windows)" "[DISEÑO] falta el campo FUENTE" "$out"
assert_not_contains "…sin la carpeta temporal" "evo-precommit." "$out"
git -C "$proj" rm -q --cached diseno.md

# Lo que cuenta es el staging: arreglar el archivo sin hacer git add no basta.
printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/prompt malo.md"
commit "arreglado sin stagear" >/dev/null
assert_eq "arreglo sin git add → sigue bloqueado" "1" "$?"
printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/prompt malo.md"
git -C "$proj" reset -q -- "prompt malo.md"
printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/staged.md"
git -C "$proj" add staged.md
printf '%s\n' '<!-- EVO · ROTO: sin campos -->' > "$proj/staged.md"
commit "staging bueno, carpeta rota" >/dev/null
assert_eq "staging bueno aunque la carpeta esté rota → pasa" "0" "$?"
git -C "$proj" add "prompt malo.md"

out=$(cd "$proj" && EVO_LINT="$WORK/no-existe.py" HOME="$WORK" \
  git -c user.name=Prueba -c user.email=prueba@example.com commit -q -m "sin validador" 2>&1)
assert_eq "sin validador deja pasar el commit" "0" "$?"
assert_contains "…avisando" "salto la validación" "$out"

git -C "$proj" rm -q --cached "prompt bueno.md"
commit "borrado" >/dev/null
assert_eq "un commit que solo borra no valida nada" "0" "$?"

# EVO_LINT relativo (a la raíz del proyecto) y un archivo en subcarpeta.
mkdir -p "$proj/docs" "$proj/herramientas"
cp "$REPO/tools/evo_lint.py" "$proj/herramientas/"
printf '%s\n' '<!-- EVO · ROTO: sin campos -->' > "$proj/docs/sub.md"
git -C "$proj" add docs/sub.md
out=$(cd "$proj" && EVO_LINT=herramientas/evo_lint.py HOME="$WORK" \
  git -c user.name=Prueba -c user.email=prueba@example.com commit -q -m "subcarpeta" 2>&1)
assert_eq "EVO_LINT relativo + subcarpeta → bloquea" "1" "$?"
assert_contains "…con la ruta relativa al proyecto" "docs/sub.md:1: error" "$out"

finish
