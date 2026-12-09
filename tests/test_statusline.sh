#!/usr/bin/env bash
# Pruebas de statusline.sh: lectura de evo-score, rango 1–10, colores y nombre de carpeta.
# shellcheck source=tests/lib.sh
. "$(dirname "$0")/lib.sh"

SCORE="$WORK/evo-score"

# $1 = contenido de evo-score (admite \n y \r), $2 = JSON de entrada. Imprime la barra sin colores.
bar() {
  printf '%b' "$1" > "$SCORE"
  printf '%s' "$2" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh" | strip_ansi
}
J='{"workspace":{"current_dir":"/home/u/mi proyecto"},"cwd":"/otro"}'

echo "statusline.sh"
assert_eq "notas válidas" "mi proyecto  DF 5/10  Prompt 9/10" "$(bar 'DF=5\nPROMPT=9\n' "$J")"
assert_eq "10 es válido" "mi proyecto  DF 10/10  Prompt 1/10" "$(bar 'DF=10\nPROMPT=1\n' "$J")"
assert_eq "fuera de rango → guion" "mi proyecto  DF —  Prompt —" "$(bar 'DF=15\nPROMPT=-3\n' "$J")"
assert_eq "cero → guion (aún sin calificar)" "mi proyecto  DF —  Prompt —" "$(bar 'DF=0\nPROMPT=0\n' "$J")"
assert_eq "ceros a la izquierda" "mi proyecto  DF 7/10  Prompt 7/10" "$(bar 'DF=07\nPROMPT=007\n' "$J")"
assert_eq "texto basura → guion" "mi proyecto  DF —  Prompt —" "$(bar 'DF=abc\nPROMPT=\n' "$J")"
assert_eq "fin de línea CRLF" "mi proyecto  DF 7/10  Prompt 4/10" "$(bar 'DF=7\r\nPROMPT=4\r\n' "$J")"
assert_eq "solo DF" "mi proyecto  DF 2/10  Prompt —" "$(bar 'DF=2\n' "$J")"

rm -f "$SCORE"
out=$(printf '%s' "$J" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh" | strip_ansi)
assert_eq "sin archivo de notas" "mi proyecto  DF —  Prompt —" "$out"

assert_eq "ruta de Windows" "proj" "$(bar 'DF=3\n' '{"workspace":{"current_dir":"C:\\Users\\fran\\proj"}}' | cut -d' ' -f1)"
assert_eq "ruta de Windows con barra final" "proj" "$(bar 'DF=3\n' '{"workspace":{"current_dir":"C:\\Users\\fran\\proj\\"}}' | cut -d' ' -f1)"
assert_eq "ruta con barra final" "proj" "$(bar 'DF=3\n' '{"workspace":{"current_dir":"/home/u/proj/"}}' | cut -d' ' -f1)"
assert_eq "raíz" "/" "$(bar 'DF=3\n' '{"workspace":{"current_dir":"/"}}' | cut -d' ' -f1)"

# El JSON escapa " y \ dentro de las rutas: hay que decodificarlos, no cortar en la primera comilla.
assert_eq "comillas en el nombre" 'mi "proj"  DF 3/10  Prompt —' "$(bar 'DF=3\n' '{"workspace":{"current_dir":"/home/u/mi \"proj\""}}')"
assert_eq "Windows con comillas" 'a"b  DF 3/10  Prompt —' "$(bar 'DF=3\n' '{"workspace":{"current_dir":"C:\\Users\\a\"b"},"cwd":"C:\\x"}')"
assert_eq "\\ justo antes de la comilla de cierre" "proj" "$(bar 'DF=3\n' '{"workspace":{"current_dir":"C:\\proj\\"},"model":{"id":"x"}}' | cut -d' ' -f1)"
assert_eq "sin current_dir usa cwd" "solo-cwd" "$(bar 'DF=3\n' '{"cwd":"/x/solo-cwd"}' | cut -d' ' -f1)"
assert_eq "JSON en varias líneas" "multi" "$(bar 'DF=3\n' $'{\n  "workspace": {\n    "current_dir": "/x/multi"\n  }\n}' | cut -d' ' -f1)"

out=$(cd "$WORK" && printf '' | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh" | strip_ansi)
assert_contains "sin JSON usa la carpeta actual" "$(basename "$WORK")" "$out"

printf 'DF=8\nPROMPT=2\n' > "$SCORE"
raw=$(printf '%s' "$J" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_contains "DF alto en rojo" $'\033[31m8/10' "$raw"
assert_contains "Prompt bajo en rojo" $'\033[31m2/10' "$raw"
printf 'DF=2\nPROMPT=9\n' > "$SCORE"
raw=$(printf '%s' "$J" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_contains "DF bajo en verde" $'\033[32m2/10' "$raw"
assert_contains "Prompt alto en verde" $'\033[32m9/10' "$raw"
raw=$(printf '%s' '{"workspace":{"current_dir":"/x/a\\tb"}}' | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_not_contains "no interpreta secuencias del nombre" $'\t' "$raw"

printf 'DF=8\nPROMPT=9\n' > "$SCORE"
touch -t 202001010000 "$SCORE"
raw=$(printf '%s' "$J" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_contains "nota vieja: se atenúa" $'\033[2m8/10' "$raw"
assert_not_contains "nota vieja: sin color de rango" $'\033[31m' "$raw"
assert_eq "nota vieja: sigue mostrando los números" "mi proyecto  DF 8/10  Prompt 9/10" "$(printf '%s' "$raw" | strip_ansi)"
raw=$(printf '%s' "$J" | EVO_SCORE_MAX_AGE_MIN=0 EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_contains "EVO_SCORE_MAX_AGE_MIN=0 nunca atenúa" $'\033[31m8/10' "$raw"
touch "$SCORE"
raw=$(printf '%s' "$J" | EVO_SCORE_FILE="$SCORE" bash "$REPO/statusline.sh")
assert_contains "nota reciente: con color" $'\033[31m8/10' "$raw"

finish
