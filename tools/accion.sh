#!/usr/bin/env bash
# Paso de la GitHub Action de Evoprompting (action.yml): corre evo_lint.py con anotaciones de GitHub.
# Las entradas llegan por variables de entorno, nunca interpoladas en el script:
#   EVO_RUTAS      archivos o carpetas separados por espacios (por defecto "."); admite comodines
#                  como prompts/*.md y, con bash 4+, **/SKILL.md
#   EVO_ESTRICTO   "true": los avisos también hacen fallar el paso
#   EVO_SECCIONES  archivos Markdown donde exigir una EVO por sección ##
#   EVO_LINT       ruta de evo_lint.py (por defecto, junto a este script)
# Sale con 0 si todo está bien, 1 si hay errores y 2 si una ruta no existe o falta Python.

lint="${EVO_LINT:-$(dirname "$0")/evo_lint.py}"
python=""
for candidate in python3 python; do
  if "$candidate" -c 'import sys; sys.exit(sys.version_info[0] != 3)' >/dev/null 2>&1; then
    python=$candidate
    break
  fi
done
if [ -z "$python" ]; then
  echo "::error title=EVO::no encontré Python 3 en el runner (usa actions/setup-python)"
  exit 2
fi

export PYTHONIOENCODING=utf-8  # GitHub espera UTF-8; en Windows Python usaría cp1252
shopt -s globstar 2>/dev/null || true  # "**" en bash 4+; el bash 3.2 de macOS no lo tiene
args=(--formato github)
case ${EVO_ESTRICTO:-false} in true | True | TRUE | 1 | yes) args+=(--estricto) ;; esac

# Separar por espacios y expandir comodines es justo lo que se quiere aquí.
# shellcheck disable=SC2206
rutas=(${EVO_RUTAS:-.})
[ "${#rutas[@]}" -gt 0 ] || rutas=(.)
status=0
"$python" "$lint" "${args[@]}" -- "${rutas[@]}" || status=$?

if [ -n "${EVO_SECCIONES// /}" ]; then
  # shellcheck disable=SC2206
  secciones=($EVO_SECCIONES)
  "$python" "$lint" "${args[@]}" --secciones -- "${secciones[@]}" || {
    code=$?
    [ "$code" -gt "$status" ] && status=$code
  }
fi
exit "$status"
