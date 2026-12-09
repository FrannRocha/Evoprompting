#!/usr/bin/env bash
# Corre todas las pruebas del repo. Uso: bash tests/run.sh
cd "$(dirname "$0")/.." || exit 1
status=0

bash tests/test_statusline.sh || status=1
echo
bash tests/test_install.sh || status=1
echo
bash tests/test_hook.sh || status=1
echo
bash tests/test_accion.sh || status=1
echo
echo "evo_lint.py"
PY=python3
"$PY" -c 'import sys' >/dev/null 2>&1 || PY=python
"$PY" -m unittest discover -s tests -p 'test_*.py' || status=1

if [ "$status" -eq 0 ]; then echo "✓ Todas las pruebas pasaron"; else echo "✗ Hay pruebas que fallaron"; fi
exit "$status"
