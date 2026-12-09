# Áreas de oportunidad — seguimiento

Bitácora de mejoras del repo: qué se encontró, por qué importa y su estado. Se trabaja una mejora por iteración, de mayor a menor impacto; cada una va en su propio commit.

Estados: `[x]` hecha · `[ ]` pendiente · `[~]` requiere decisión del autor (no se toca sin confirmar).

**Estado al 2026-12-09:** cerrados 38 ítems: la versión 2.3.0 (robustez, validador, pruebas, CI), la 2.4.0 (`--arreglar`, Action, pre-commit.com, hook sobre el staging, "Prompt", barra con comillas, resumen en inglés) y, en `[Unreleased]`, H9–H11 (carpetas generadas, Action con comodines y probada en 3 sistemas, UTF-8 en Windows). Decisiones del autor: A1 y A3 se resolvieron con criterio propio (reversibles) y A2 con la URL que dio el autor; no queda ninguna pendiente. Pruebas: `bash tests/run.sh` (29 + 38 + 14 + 14 + 49 + 3). La CI pasa en Linux, macOS y Windows.

## Críticas (rompen algo hoy)

- [x] **C1 · Frontmatter de `SKILL.md` es YAML inválido.** La descripción no lleva comillas y contiene `: ` (p. ej. "anotar es automático: cada bloque…"), lo que un parser YAML estricto rechaza (`mapping values are not allowed here`). Según el cargador, la skill no se registra o pierde la descripción con la que se activa.
- [x] **C2 · Descripción de 1033 caracteres.** El estándar de Agent Skills limita `description` a 1024; un validador del estándar la marca como inválida.
- [x] **C3 · `install.sh` no entrecomilla la ruta en el `command` de la statusLine.** Con un `$HOME` con espacios (común en Windows: `C:\Users\Juan Pérez`) la barra no corre.
- [x] **C4 · `statusline.sh` no valida el rango 1–10.** `DF=15` se pinta como `15/10`.
- [x] **C5 · `statusline.sh` con rutas de Windows.** El JSON trae `C:\\Users\\…`; `basename` no corta por `\` y la barra muestra la ruta completa.
- [x] **C6 · Fin de línea CRLF.** Sin `.gitattributes`, un clon en Windows con `core.autocrlf=true` convierte los `.sh` a CRLF y bash falla (`$'\r': command not found`).

## Robustez del instalador

- [x] **R1 · Sin respaldo de `settings.json`.** Se reescribe el archivo del usuario sin copia previa.
- [x] **R2 · `settings.json` inválido = traceback de Python** y aborto por `set -e`, sin explicar qué hacer.
- [x] **R3 · Sin `python3` no hay edición automática**, aunque `jq` esté instalado.
- [x] **R4 · Sin desinstalador.** No hay forma limpia de quitar la statusLine ni la regla `--siempre` de `~/.claude/CLAUDE.md`.
- [x] **R5 · Sin `--help`** y las banderas no se pueden combinar ni se validan (una bandera desconocida se ignora en silencio).

## Herramientas (los "planes futuros" del CHANGELOG)

- [x] **H1 · Validador EVO sin depender de Claude** (`tools/evo_lint.py`): revisa que cada comentario EVO tenga los 5 campos en orden, `CAMBIOS` fechado y `EFECTIVIDAD` presente; también valida el frontmatter de `SKILL.md` (YAML válido, `name`, `description` ≤ 1024). Es el modo `auditar` como CLI.
- [x] **H2 · Pruebas automatizadas** de `statusline.sh`, `install.sh` y el validador (bash puro + Python estándar, sin dependencias).
- [x] **H3 · CI en GitHub Actions**: shellcheck + pruebas + validador sobre `SKILL.md` (el repo se audita a sí mismo).
- [x] **H4 · Hook de pre-commit opcional** que corre el validador sobre los archivos en staging.

- [x] **H5 · `arreglar` sin Claude.** El CLI solo audita. Hay arreglos mecánicos seguros que no necesitan criterio: migrar `VIBE` → `EVO` con su línea fechada en `CAMBIOS`, quitar el `ninguno` que quedó junto a una fecha, completar `EFECTIVIDAD: sin medir` / `CAMBIOS: ninguno` cuando faltan al final. Debe mostrar el diff y escribir solo con confirmación explícita (el mismo gate que `arreglar` en `SKILL.md` §11).

- [x] **H6 · El hook valida la carpeta de trabajo, no el staging.** Un archivo roto en staging que se arregla sin `git add` pasaba la validación y el commit llevaba la versión rota.

- [x] **H7 · Integraciones.** Usar el validador en otro repo exige copiar el script. Falta una Action reutilizable (`uses: FrannRocha/Evoprompting@…`) que marque los errores junto a la línea del PR (`--formato github`) y un hook para [pre-commit](https://pre-commit.com) (`.pre-commit-hooks.yaml`).

- [x] **H8 · El hook mostraba la carpeta temporal en Windows.** Recortaba `"$tmp/"` del texto, pero Python ve esa carpeta como `C:\…\Temp\…` y no coincidía (falló la CI de Windows).

- [x] **H9 · El validador recorre carpetas generadas** (`.tox`, `.mypy_cache`, `.next`…): miles de archivos ajenos que vuelven lento `evo_lint.py .` y la Action.

- [x] **H10 · La Action solo se probaba en el caso feliz.** Con `rutas: "prompts/*.md"` fallaba (no expandía comodines), la descripción de `secciones` se cortaba en `##` y nunca corría en macOS ni Windows.

- [x] **H11 · Acentos rotos en Windows.** Al escribir a una tubería, Python en Windows usa cp1252: las anotaciones de la Action salían como `secci�n` (GitHub espera UTF-8) y los mensajes del hook también.

## Experiencia de uso

- [x] **U1 · Calificación vieja en la barra.** `~/.claude/evo-score` es global: al abrir otro proyecto la barra muestra la nota de una tarea anterior como si fuera actual. Atenuarla cuando el archivo es viejo.
- [x] **U2 · README sin sección de desarrollo** (cómo correr pruebas y validador) ni instrucciones para subir la skill a claude.ai. La sección "Desarrollo" llegó con H3; para claude.ai se agregó `tools/empaquetar.py`, porque el ZIP debe tener la carpeta `evoprompting/` (minúsculas) en la raíz y el clon se llama `Evoprompting/`.
- [x] **U3 · Plantillas de issues/PR** (`.github/`) que reflejen lo que pide `CONTRIBUTING.md` (etiquetas `enhancement`, `question`).

## Encontradas en la segunda pasada

- [x] **S1 · La skill ordena escribir `~/.claude/evo-score` en cualquier entorno.** En claude.ai o en otra herramienta no hay `~/.claude` ni barra: la instrucción gasta una llamada a herramientas o falla. Debe aplicar solo cuando hay sistema de archivos local (Claude Code).
- [x] **W1 · Windows no se prueba.** Claude Code en Windows corre la statusLine con Git Bash, pero la CI solo cubre Linux y macOS.
- [x] **E1 · `example.md` Ejemplo 8 no sigue §6.1.** La salida de `evaluar` no abría con la línea `📊 Dificultad · Prompt` ni traía el consejo para la próxima iteración (Prompt ≤ 6).
- [x] **U5 · La barra se corta con comillas en el nombre de la carpeta.** El JSON de Claude Code escapa `"` y `\` (`"mi \"proj\""`) y `statusline.sh` cortaba el valor en la primera comilla. Tampoco usaba `cwd` si faltaba `workspace.current_dir`. Se resuelve con `sed` (sin depender de `jq`, que no siempre está, sobre todo en Windows).
- [x] **U4 · El README no dice cómo actualizar.** Quien instaló antes necesita `git pull` y volver a correr `install.sh` para recibir, por ejemplo, la ruta entre comillas.
- [x] **V2 · Cerrar la versión 2.4.0 y resumen en inglés.** El README solo estaba en español; quien llega desde la Action o pre-commit.com no sabía qué era el proyecto.
- [x] **V1 · Cerrar la versión 2.3.0.** Todo lo de esta ronda está en `[Unreleased]`; falta fecharlo y numerarlo.

## Documentación y ejemplos

- [x] **D1 · Typo en README:** "evoprompteé" → "evopromptee".
- [x] **D2 · `example.md` Ejemplo 3** usa `re.match` sin `import re`.
- [x] **D3 · `example.md` Ejemplo 10** escribe `CAMBIOS: ninguno → 2026-07-02 → …`, contradiciendo el formato (al primer cambio, `ninguno` se reemplaza por la línea fechada, como en el README).

## Requieren decisión del autor

- [x] **A1 · "Promt" vs "Prompt".** La barra dice `Promt` y el chat dice `Prompt`. Parece typo (el proyecto ya corrigió "Evopromting"), pero se usa de forma deliberada en README, CHANGELOG e instalador; no se cambia sin confirmación. **Decidido 2026-12-09** (el usuario pidió mejorar todo sin consultarle): se unifica a "Prompt", con migración de la regla vieja; se revierte cambiando la etiqueta en `statusline.sh`.
- [x] **A2 · `CONTRIBUTING.md` dice "contáctame en LinkedIn"** sin enlace. Falta la URL real. **Resuelto 2026-12-09:** el autor dio la URL; se enlaza sin los parámetros de rastreo (`utm_…`).
- [x] **A3 · `description` de 947 caracteres vs. 200 en claude.ai.** La especificación de Agent Skills y la documentación para desarrolladores de Claude permiten 1024, pero el artículo de ayuda de claude.ai ("How to create custom skills") dice 200 máximo. No se sabe cuál aplica la subida; acortarla a 200 perdería detalle con el que Claude decide cuándo activar la skill. `tools/empaquetar.py` avisa; decidir si se acorta. **Resuelto 2026-12-09** sin perder detalle: `empaquetar.py --corta` arma el ZIP con una descripción de 194 caracteres; el repo conserva la de 947 para Claude Code.

## Registro

| Fecha | Ítem | Resumen |
|---|---|---|
| 2026-12-09 | C1, C2 | Frontmatter de `SKILL.md` entre comillas y con 947 caracteres. |
| 2026-12-09 | C3 | Ruta de la statusLine entre comillas; instalaciones viejas se actualizan. Probado con `$HOME` = `…/Juan Pérez` en 6 escenarios. |
| 2026-12-09 | C4, C5 | `statusline.sh`: notas fuera de 1–10 → `—`; carpeta cortada por `/` y `\`; salida con `%s` en vez de `%b`. |
| 2026-12-09 | C6 | `.gitattributes` con `eol=lf` para todo el texto. |
| 2026-12-09 | R1, R2, R3 | Respaldo + escritura atómica de `settings.json`; JSON inválido explicado sin traceback; `jq` como alternativa a `python3`. Probado con Python, solo `jq` y sin ninguno. |
| 2026-12-09 | R4, R5 | `--desinstalar` (barra, regla `--siempre`, evo-score; con respaldo) y `--help`; opciones desconocidas → código 2. |
| 2026-12-09 | H1 | `tools/evo_lint.py`: campos, orden, etiqueta, fechas, VIBE, frontmatter, `--secciones`. Detecta los dos bugs originales del frontmatter y el error de `example.md` (D3). |
| 2026-12-09 | D1, D2, D3 | Typo del README, `import re` en el Ejemplo 3 y `CAMBIOS` del Ejemplo 10. `evo_lint.py .` queda en 0 errores y 0 avisos. |
| 2026-12-09 | H2 | `tests/`: 19 + 31 + 35 pruebas sin dependencias; `bash tests/run.sh` las corre todas. |
| 2026-12-09 | H3 | CI: pruebas en ubuntu + macOS, validador estricto, `--secciones` y shellcheck; insignia y sección "Desarrollo" en el README. |
| 2026-12-09 | H4 | `hooks/pre-commit` + 7 pruebas; documentado en el README. La autovalidación del repo detectó el EVO roto a propósito de la prueba nueva (se marcó `ignore-file`). |
| 2026-12-09 | U1 | Nota de más de 12 h en gris y sin color (`EVO_SCORE_MAX_AGE_MIN`, `find -mmin` portable); 5 pruebas nuevas. |
| 2026-12-09 | U2 | `tools/empaquetar.py` + 2 pruebas + sección "En claude.ai" del README; `dist/` en `.gitignore`. Se registra A3 (límite de 200 caracteres). |
| 2026-12-09 | U3 | Plantillas de bug, mejora, pregunta y PR; `CONTRIBUTING.md` las enlaza. Se agregan S1, W1 y V1 al seguimiento. |
| 2026-12-09 | S1 | `SKILL.md` §6.1: escribir `evo-score` solo en Claude Code; línea fechada en el `CAMBIOS` del bloque DIFICULTAD. |
| 2026-12-09 | W1 | Windows en la CI (Git Bash). De paso: `python3` de la Microsoft Store ya no bloquea la vía `jq` (prueba nueva que falla con el instalador anterior) y los scripts de Python no se caen en consolas cp1252. |
| 2026-12-09 | E1 | Ejemplo 8 con la línea de calificación, la nota de Prompt y el consejo de mejora. |
| 2026-12-09 | U4 | Sección "Actualizar" en el README. |
| 2026-12-09 | V1 | CHANGELOG cerrado como `[2.3.0] — 2026-12-09` (Fixed / Changed / Added / Rationale); planes futuros actualizados. Corregida una afirmación no verificada ("claude.ai rechaza la subida") en C2 y en el CHANGELOG. |
| 2026-12-09 | H5 | `evo_lint.py --arreglar [--escribir]` + 11 pruebas; README y `SKILL.md` §11 actualizados. |
| 2026-12-09 | A1 | "Promt" → "Prompt" en barra, README, instalador, regla `--siempre` y `SKILL.md` §6.1; migración y desinstalación de la regla vieja con 5 pruebas. |
| 2026-12-09 | A3 | `empaquetar.py --corta` (descripción de 194 caracteres solo en el ZIP) + prueba que verifica que el resto del SKILL.md es idéntico y pasa el validador. |
| 2026-12-09 | H6 | El hook exporta el staging con `git checkout-index` y valida eso; 4 pruebas (incluida la que fallaba con el hook anterior). |
| 2026-12-09 | H8 | El hook corre el validador dentro de la carpeta temporal con rutas relativas; `EVO_LINT` relativo o `C:/…` se resuelve antes. Prueba nueva con subcarpeta. |
| 2026-12-09 | H7 | `evo_lint.py --formato github`, `action.yml` (composite; entradas por variables de entorno, sin interpolarlas en el script), `.pre-commit-hooks.yaml` (probado con `pre-commit try-repo`) y la CI del repo usando su propia Action. |
| 2026-12-09 | U5 | `statusline.sh` decodifica `\"` y `\\` del JSON y cae a `cwd`; 5 pruebas (3 fallaban con la versión anterior). |
| 2026-12-09 | V2 | CHANGELOG cerrado como `[2.4.0] — 2026-12-09` con Rationale y conteo de pruebas; resumen plegable en inglés en el README. |
| 2026-12-09 | H9 | `SKIP_DIRS` con las carpetas de caché y build más comunes; prueba que confirma que `.claude/` sí se revisa. |
| 2026-12-09 | H10 | `tools/accion.sh` (comodines, `**`, códigos 0/1/2) + 14 pruebas; descripción de `secciones` entre comillas; la Action corre en la matriz de 3 sistemas. |
| 2026-12-09 | H11 | `--formato github` reconfigura la salida a UTF-8; la Action y el hook exportan `PYTHONIOENCODING=utf-8`. Prueba de Python con `PYTHONIOENCODING=cp1252` y prueba del hook con una etiqueta `DISEÑO`; ambas fallan sin el arreglo. |
| 2026-12-09 | A2 | Enlace a LinkedIn en la sección "Preguntas" de `CONTRIBUTING.md`. |
