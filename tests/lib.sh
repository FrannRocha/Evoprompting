#!/usr/bin/env bash
# Utilidades mínimas de prueba para los scripts de bash (sin dependencias).

# shellcheck disable=SC2034  # se usa en los archivos de prueba que cargan este
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS=0
FAIL=0
WORK="$(mktemp -d "${TMPDIR:-/tmp}/evo-tests.XXXXXX")"
trap 'rm -rf "$WORK"' EXIT

# Python 3 para las pruebas: en Windows suele llamarse "python".
PY=python3
"$PY" -c 'import sys' >/dev/null 2>&1 || PY=python
# Git Bash en Windows (MSYS/MinGW): algunas pruebas de PATH reducido no aplican ahí.
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) IS_WINDOWS=1 ;; *) IS_WINDOWS=0 ;; esac

skip() { printf '  - %s (se salta: %s)\n' "$1" "$2"; }

# Crea un $HOME de prueba con espacios y acento, como los de Windows.
new_home() {
  local base
  base="$(mktemp -d "$WORK/home.XXXXXX")"
  TEST_HOME="$base/Juan Pérez"
  mkdir -p "$TEST_HOME/.claude"
}

# Quita los códigos de color ANSI.
ESC="$(printf '\033')"
strip_ansi() { sed "s/${ESC}\[[0-9;]*m//g"; }  # sin \x1b: el sed de macOS no lo entiende

ok() { PASS=$((PASS + 1)); printf '  ✓ %s\n' "$1"; }
ko() { FAIL=$((FAIL + 1)); printf '  ✗ %s\n' "$1"; [ -n "${2:-}" ] && printf '      %s\n' "$2"; }

assert_eq() {  # $1 = descripción, $2 = esperado, $3 = obtenido
  if [ "$2" = "$3" ]; then ok "$1"; else ko "$1" "esperado [$2], obtenido [$3]"; fi
}

assert_contains() {  # $1 = descripción, $2 = aguja, $3 = pajar
  case $3 in *"$2"*) ok "$1" ;; *) ko "$1" "no contiene [$2] en [$3]" ;; esac
}

assert_not_contains() {
  case $3 in *"$2"*) ko "$1" "contiene [$2]" ;; *) ok "$1" ;; esac
}

finish() {
  printf '%d pasaron, %d fallaron\n' "$PASS" "$FAIL"
  [ "$FAIL" -eq 0 ]
}
