#!/usr/bin/env bash
# Pruebas de tools/accion.sh, el paso de la GitHub Action (action.yml).
# evo-lint: ignore-file — contiene comentarios EVO rotos a propósito.
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

echo "tools/accion.sh (GitHub Action)"
proj="$WORK/proyecto"
mkdir -p "$proj/prompts/sub" "$proj/docs"
good='<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->'
printf '%s\n' "$good" > "$proj/prompts/bueno.md"
printf '%s\n' '<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->' \
  > "$proj/prompts/sub/malo.md"
printf '%s\n' "${good/EVO/VIBE}" > "$proj/docs/viejo.md"
printf '# Guía\n\n## Sección sin EVO\n\nTexto.\n' > "$proj/docs/guia.md"

accion() {  # entorno: EVO_RUTAS, EVO_ESTRICTO, EVO_SECCIONES (los demás, vacíos)
  (cd "$proj" && env EVO_RUTAS="${EVO_RUTAS-}" EVO_ESTRICTO="${EVO_ESTRICTO-}" EVO_SECCIONES="${EVO_SECCIONES-}" \
    bash "$REPO/tools/accion.sh" 2>&1)
}

out=$(EVO_RUTAS="prompts/*.md" accion)
assert_eq "comodín: solo el nivel indicado → pasa" "0" "$?"
assert_not_contains "…sin entrar a subcarpetas" "malo.md" "$out"

out=$(EVO_RUTAS="prompts" accion)
assert_eq "carpeta con un EVO roto → falla" "1" "$?"
assert_contains "…con anotación de GitHub" "::error file=prompts/sub/malo.md,line=1,title=EVO::" "$out"

out=$(EVO_RUTAS="" accion)
assert_eq "rutas vacías = todo el proyecto" "1" "$?"
assert_contains "…y encuentra el roto" "malo.md" "$out"

out=$(EVO_RUTAS="docs/viejo.md" accion)
assert_eq "aviso sin estricto → pasa" "0" "$?"
assert_contains "…como ::warning" "::warning file=docs/viejo.md" "$out"
EVO_RUTAS="docs/viejo.md" EVO_ESTRICTO=true accion >/dev/null
assert_eq "aviso con estricto=true → falla" "1" "$?"

out=$(EVO_RUTAS="prompts/bueno.md" EVO_SECCIONES="docs/guia.md" accion)
assert_eq "sección ## sin EVO → falla" "1" "$?"
assert_contains "…y lo marca en ese archivo" "file=docs/guia.md,line=3,title=EVO::sección sin comentario EVO" "$out"

EVO_RUTAS="no-existe/*.md" accion >/dev/null
assert_eq "comodín sin coincidencias → código 2" "2" "$?"

if bash -c 'shopt -s globstar' 2>/dev/null; then
  out=$(EVO_RUTAS="**/malo.md" accion)
  assert_eq "** recorre subcarpetas (bash 4+)" "1" "$?"
  assert_contains "…y encuentra el roto" "prompts/sub/malo.md" "$out"
else
  skip "** recorre subcarpetas" "bash sin globstar"
fi

finish
