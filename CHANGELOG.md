# Changelog

Todos los cambios notables en este proyecto serán documentados en este archivo.

## [Unreleased]

### Fixed
- **La Action no expandía comodines**: `rutas: "prompts/*.md"` llegaba literal a `evo_lint.py` y fallaba con "no existe". Ahora se expanden (`**` también, con bash 4+). La descripción de la entrada `secciones` se cortaba en `##` (YAML lo leía como comentario).
- **Acentos rotos en Windows** en las anotaciones de la Action y en los mensajes del hook (`secci�n`): Python escribía cp1252 a la tubería. `--formato github` siempre sale en UTF-8 (lo que GitHub espera) y la Action y el hook fuerzan UTF-8, como git. Lo detectó la CI de Windows; 2 pruebas nuevas que fallan sin el arreglo.

### Changed
- **La lógica de la Action vive en `tools/accion.sh`**: se puede probar (14 pruebas en `tests/test_accion.sh`) y pasa por shellcheck. La CI corre la Action también en macOS y Windows.
- **`evo_lint.py` salta más carpetas generadas** al revisar una carpeta: `.tox`, `.nox`, `.mypy_cache`, `.pytest_cache`, `.ruff_cache`, `.next`, `.nuxt`, `.cache`, `.hg` y `.svn`, además de `.git`, `node_modules`, `venv`, `dist` y `build`. Las demás carpetas ocultas (`.claude`, `.github`) se siguen revisando.

## [2.4.0] — 2026-12-09

### Fixed
- **El hook de pre-commit valida lo que entra al commit**: antes revisaba la carpeta de trabajo, así que un archivo roto en staging que luego se arreglaba sin `git add` pasaba y el commit llevaba la versión rota. Ahora exporta el staging con `git checkout-index` y valida eso; los mensajes muestran las rutas del proyecto. 4 pruebas nuevas.
- **Hook en Windows**: los mensajes mostraban la carpeta temporal (`C:\…\Temp\evo-precommit.…`) porque el recorte de `"$tmp/"` no coincidía con la ruta que ve Python. Ahora el validador corre dentro de esa carpeta con las rutas del proyecto. Un `EVO_LINT` relativo sigue funcionando.
- **La barra con comillas en el nombre de la carpeta**: el JSON escapa `"` y `\`, y `statusline.sh` cortaba la ruta en la primera comilla (`mi "proj"` se mostraba como `mi`). Ahora decodifica `\"` y `\\`, y usa `cwd` si falta `workspace.current_dir`.

### Changed
- **"Promt" → "Prompt"** en la barra, el README, el instalador y la regla `--siempre`: era un typo y la barra no decía lo mismo que la línea `📊 Dificultad · Prompt` del chat. `install.sh --siempre` reemplaza la regla vieja por la nueva y `--desinstalar` quita cualquiera de las dos. El archivo `evo-score` no cambia (ya usaba `PROMPT=`).

### Added
- **`empaquetar.py --corta`**: ZIP para claude.ai con una descripción de 194 caracteres, por si la subida rechaza la completa (la ayuda de claude.ai habla de 200 como máximo; la especificación, de 1024). El `SKILL.md` del repo no cambia.
- **`evo_lint.py --arreglar`**: el modo `arreglar` para lo mecánico, sin Claude. Migra `VIBE` → `EVO` con su línea fechada en `CAMBIOS`, quita el `ninguno` que quedó junto a una fecha y completa `EFECTIVIDAD: sin medir` / `CAMBIOS: ninguno` cuando faltan al final. Muestra el diff y solo escribe con `--escribir` (el mismo gate que `SKILL.md` §11). No toca comentarios de varias líneas ni lo que pide criterio; respeta los pragmas `evo-lint: ignore` y conserva los fines de línea CRLF. 11 pruebas nuevas. `SKILL.md` §11 lo usa en el modo `arreglar`.
- **GitHub Action reutilizable** (`action.yml`): `uses: FrannRocha/Evoprompting@…` con las entradas `rutas`, `estricto` y `secciones`; los errores salen como anotaciones junto a la línea del PR. La CI del propio repo la usa.
- **Hook para [pre-commit](https://pre-commit.com)** (`.pre-commit-hooks.yaml`, `id: evo-lint`).
- **`evo_lint.py --formato github`**: imprime los hallazgos como comandos `::error`/`::warning` de GitHub Actions.
- **Resumen en inglés** (plegable) al inicio del README: qué es, cómo instalarlo y cómo validar.
- Pruebas: 29 de `statusline.sh`, 38 de `install.sh`, 13 del hook, 47 de `evo_lint.py` y 3 de `empaquetar.py`.

### Rationale
La 2.3.0 hizo validable el formato; la 2.4.0 lo lleva a donde ya trabajas: el validador arregla lo mecánico sin Claude, corre en tu CI como Action o en tu repo como hook de pre-commit.com, y marca cada error junto a la línea del PR. El hook ahora revisa lo que de verdad entra al commit (el staging), y la barra dice "Prompt" como el chat.

## [2.3.0] — 2026-12-09

### Fixed
- **Frontmatter de `SKILL.md` válido**: la descripción iba sin comillas y contenía `: `, que un parser YAML estricto rechaza (`mapping values are not allowed here`); además medía 1033 caracteres, por encima del máximo de 1024 de la especificación de Agent Skills. Ahora va entre comillas y mide 947, con el mismo contenido.
- **`install.sh` con rutas con espacios**: el `command` de la statusLine ahora lleva la ruta entre comillas (`bash "…/statusline.sh"`); antes, un `$HOME` con espacios (p. ej. `C:\Users\Juan Pérez`) dejaba la barra sin funcionar. Las instalaciones previas se actualizan solas al volver a correr `install.sh`.
- **`install.sh` edita `settings.json` sin riesgo**: guarda un respaldo (`settings.json.evoprompting.bak`) y escribe de forma atómica. Si el archivo no es JSON válido ya no aborta con un traceback de Python: lo explica, no lo modifica y muestra qué agregar a mano. Un `settings.json` vacío se trata como nuevo.
- **Windows: `python3` de la Microsoft Store.** `install.sh` y el hook de pre-commit tomaban por válido ese acceso directo (existe, pero falla al ejecutarse) y nunca intentaban `jq`. Ahora buscan un Python 3 que de verdad corra (`python3` o `python`). Los scripts de Python ya no se caen con `UnicodeEncodeError` en consolas que no son UTF-8.
- **`statusline.sh` solo acepta notas de 1 a 10**: un `DF=15` ya no se pinta como `15/10` (se muestra `—`); los ceros a la izquierda (`PROMPT=07`) se normalizan.
- **`statusline.sh` con rutas de Windows**: el nombre de la carpeta se corta también por `\`, así que `C:\Users\fran\proj` muestra `proj` y no la ruta completa. La salida ya no interpreta secuencias `\` del nombre de la carpeta.
- **Documentación**: typo "evoprompteé" → "evopromptee" en el README; el Ejemplo 3 de `example.md` importa `re`; el Ejemplo 10 ya no escribe `CAMBIOS: ninguno → 2026-07-02 → …` (al primer cambio, `ninguno` se reemplaza — lo detectó `evo_lint.py`); el Ejemplo 8 (`evaluar`) abre con la línea `📊 Dificultad · Prompt` de §6.1 e incluye el consejo que §6.1 exige cuando Prompt ≤ 6.

### Changed
- **`SKILL.md` §6.1: `evo-score` solo en Claude Code.** La skill pedía escribir `~/.claude/evo-score` en cualquier entorno; en claude.ai u otras herramientas no existe ni hay barra, así que ese paso se omite y basta la línea en el chat.
- **`SKILL.md` §11: `auditar` corre primero `tools/evo_lint.py`** si existe; el modelo se enfoca en lo que pide criterio (un POR QUÉ vacío de sentido, una etiqueta que no nombra el rol).
- **La barra atenúa la nota vieja**: `~/.claude/evo-score` es uno solo para todos los proyectos, así que al abrir otro la barra mostraba la nota de una tarea anterior como si fuera actual. Si el archivo tiene más de 12 horas, los números salen en gris y sin color de rango (`EVO_SCORE_MAX_AGE_MIN`, en minutos; `0` = nunca).

### Added
- **Validador EVO `tools/evo_lint.py`** (de los planes futuros): revisa los 5 campos y su orden, la etiqueta en MAYÚSCULAS, `CAMBIOS` con fechas reales y en orden, tags `VIBE` por migrar y el frontmatter de `SKILL.md` (YAML válido, `name`, `description` ≤ 1024). `--secciones` exige una EVO por sección `##`; `--estricto` cuenta los avisos como errores; `evo-lint: ignore` y `evo-lint: ignore-file` saltan una línea o un archivo. Solo biblioteca estándar (aprovecha PyYAML si está).
- **Hook de pre-commit** (`hooks/pre-commit`, de los planes futuros): detiene el commit si un comentario EVO de los archivos commiteados está roto; sin validador o sin Python, avisa y deja pasar.
- **CI en GitHub Actions** (de los planes futuros): pruebas en Linux, macOS (bash 3.2, herramientas BSD) y Windows (Git Bash, como Claude Code), validador estricto sobre todo el repo, `--secciones` sobre `SKILL.md` y shellcheck. Insignia en el README.
- **Pruebas automatizadas** (`bash tests/run.sh`, sin dependencias): 24 de `statusline.sh`, 33 de `install.sh` en un `$HOME` con espacios y acento (incluye las vías sin Python, con el `python3` de la Store y sin `jq`), 7 del hook en un repo git desechable, 35 de `evo_lint.py` (una exige que el repo pase su propio validador) y 2 de `empaquetar.py`.
- **`install.sh --desinstalar`**: quita la statusLine de Evoprompting (no toca una ajena), la regla `--siempre` de `~/.claude/CLAUDE.md` y `~/.claude/evo-score`, con respaldo `*.evoprompting.bak` de cada archivo editado.
- **`install.sh --help`** y validación de opciones: una opción desconocida o `--siempre` junto con `--desinstalar` se rechazan con código 2 en vez de ignorarse en silencio.
- **`install.sh` usa `jq` si no hay Python** para configurar la barra; antes, sin Python, solo daba instrucciones manuales. También copia el validador y el hook junto con la skill.
- **Empaquetador para claude.ai** (`tools/empaquetar.py`): arma `dist/evoprompting.zip` con la carpeta `evoprompting/` en la raíz, como exige claude.ai (el clon se llama `Evoprompting/` y no sirve tal cual), valida el frontmatter y avisa si `description` pasa de 200 caracteres, el máximo que menciona la ayuda de claude.ai.
- **`.gitattributes`** con fin de línea LF: al clonar en Windows con `core.autocrlf=true`, los `.sh` ya no quedan en CRLF (bash fallaba con `$'\r': command not found`).
- **README**: cómo actualizar, cómo desinstalar, cómo subir la skill a claude.ai, cómo validar sin Claude y sección "Desarrollo". **Plantillas de issues y PR** en `.github/`. **`MEJORAS.md`**: bitácora de áreas de oportunidad con su estado.

### Rationale
La v2 definió la metodología; la 2.3.0 la vuelve confiable. Varios errores rompían la instalación sin avisar (frontmatter inválido, rutas con espacios, el `python3` de la Store), y el formato EVO solo se podía revisar a mano. Ahora el formato se valida solo (CLI, hook y CI), el repo se audita a sí mismo en cada push y cada arreglo tiene una prueba que habría fallado antes.

## [2.2.1] — 2026-07-02

### Changed
- **Calificación en el chat sin barras de bloques**: el formato pasa de `📊 Dificultad: 6/10 ██████░░░░ …` a la línea limpia en negritas `📊 Dificultad: 6/10 · Prompt: 7/10` — los caracteres `░` se renderean como barras blancas en varias interfaces (feedback de Francisco; corregido con la reconstrucción de §8 editando solo el bloque culpable de `SKILL.md` §6.1). El mismo formato aplica en títulos y cuerpos de PR.

### Fixed
- Los archivos de la v2.2.0 (`statusline.sh`, `install.sh` y la regla de `evo-score`) no habían llegado a `main` porque el PR #2 se mergeó antes del último push; esta versión los incluye.

## [2.2.0] — 2026-07-02

### Added
- **Barra integrada a la UI de Claude Code** (`statusline.sh`): chips `DF N/10 · Promt M/10` en la statusline nativa, con color por rango (DF alto = rojo, prompt bien planteado = verde). La skill escribe las notas en `~/.claude/evo-score` (regla nueva en `SKILL.md` §6.1) y el script las pinta.
- **`install.sh`**: instala la skill y configura la statusline sin pisar una existente. Con `--siempre`, agrega una regla global (`~/.claude/CLAUDE.md`) para que DF/Promt se califiquen en **todos** los proyectos, aunque no usen Evoprompting — pensado para ayudar a iterar en cualquier lado.
- **Tip de iteración**: cuando Prompt ≤ 6, Claude dice en una línea cómo plantear mejor la próxima petición (en el chat y como parte del marcador permanente).

## [2.1.0] — 2026-07-02

### Added
- **Barra de calificación visible en Claude** (`SKILL.md` §6.1): al evaluar una tarea, la respuesta en el chat abre con `📊 Dificultad: N/10 ██████░░░░ · Prompt: M/10 ███████░░░` seguida de las razones de cada nota. Los PRs conservan la línea corta en el título y la barra al inicio del cuerpo. Aplica a cualquiera que instale la skill.

### Changed
- README: la sección de ejemplo ahora muestra **los dos casos** — prompt (el principal, con el ciclo completo de evolución ante feedback) y código — y documenta la barra de calificación.

## [2.0.1] — 2026-07-02

### Fixed
- **Nombre corregido: Evopromting → Evoprompting** (con la segunda "p") en todos los archivos. El comando pasa a `/evoprompting`. La URL del repo conserva el nombre histórico hasta que se renombre en GitHub (la redirección de GitHub cubre ambos).

### Changed
- Quitadas las menciones a modelos específicos (Fable 5): la skill es **agnóstica de modelo** — funciona con Claude, GPT, Gemini, DeepSeek o cualquier modelo que lea instrucciones. No hay nada que ajustar por modelo.

### Added
- **Calificación visible en PRs** (`SKILL.md` §6.1): cuando el trabajo termina en un pull request, el título y el cuerpo llevan la línea `Dificultad: N/10 · Prompt: M/10` (dificultad de la tarea + qué tan bien planteada estaba la petición). GitHub no permite poner datos propios junto a sus contadores +/− del diff; el título del PR es la misma fila de la lista, lo más cercano posible.

## [2.0.0] — 2026-07-02

### Changed
- **Renombrada VIBE → Evoprompting.** El tag de comentario pasa de `VIBE ·` a `EVO ·` y el comando de `/vibe` a `/evoprompting`. Los comentarios `VIBE ·` existentes siguen siendo válidos (v1 del formato) y se migran al editarlos, sin borrar su historial (ver `SKILL.md` §13).
- Archivos compañeros renombrados: `<archivo>.vibe.md` → `<archivo>.evo.md`.
- README corregido: la instalación ahora clona el repo a `~/.claude/skills/evoprompting` (antes indicaba copiar una carpeta `vibe/` que no existía).

### Added
- **Evaluación previa de la tarea** (`SKILL.md` §6, modo `evaluar`): ranking de dificultad 1–10 con criterios y umbrales de acción; inventario de recursos de la sesión con mapa de fortalezas de agentes (GPT → búsqueda web, DeepSeek → segunda opinión de bajo costo, Gemini → ecosistema Google); jerarquía de vía de ejecución (MCP primero → control directo con permiso → guiar).
- **Modo `mejorar`** (§7): reescribe la petición del usuario como prompt estructurado por partes (PERSONALIDAD, CONTEXTO, OBJETIVO, RESTRICCIONES, RECURSOS), cada parte anotada.
- **Reconstrucción ante feedback negativo** (§8): en vez de parchar a ciegas, derivar del feedback el prompt que sí habría producido lo que el usuario quería, y editar solo el bloque culpable con cambio fechado.
- **Puntuación de cooperación del usuario** (§9): 0/1/2 por respuesta; aviso directo cuando la falta de cooperación bloquea una tarea que la exige al 100%.
- **Honestidad brutal** (§10) como regla transversal.
- Ejemplos nuevos en `example.md`: bloque PERSONALIDAD, salida de `evaluar`, petición evoprompteada con `mejorar`, y reconstrucción ante feedback.

### Rationale
La v1 resolvía la memoria (comentarios por bloque). La v2 ataca el problema completo: el primer resultado de la IA da ~70% del trabajo en minutos y el otro 30% tomaba días de iteración a ciegas — la evaluación previa y la reconstrucción dirigida convierten esa iteración en cirugía.

## [1.0.0] — 2026-06-27

### Added
- Primera versión portátil de VIBE.
- 5 campos de comentario: ETIQUETA, POR QUÉ, FUENTE, EFECTIVIDAD, CAMBIOS.
- 3 modos: `anotar` (automático en proyectos adoptados), `auditar` (reportar), `arreglar` (lote con gate).
- Sintaxis para 13+ tipos de archivo (Markdown, Python, JS, SQL, JSON, etc.).
- Regla de **adopción autosuficiente** para activar en cualquier proyecto.
- Distinción clara entre instrucciones internas de IA (SÍ) y entregables (NO).

### Rationale
Extraída de una regla de proyecto para ser portátil y agnóstica del lenguaje. Pensada para que los prompts se comenten y refactoricen como código.

---

## Planes futuros

- [x] CLI autónomo para auditar/arreglar sin depender de Claude: `tools/evo_lint.py` audita (2.3.0) y hace los arreglos mecánicos con `--arreglar` (2.4.0); lo que pide criterio sigue siendo trabajo del modelo.
- [x] Validador de formato EVO en CI/CD (2.3.0), también como GitHub Action reutilizable (2.4.0).
- [x] Integración con sistemas de control de versiones: hook de pre-commit (2.3.0), validando el staging y como hook de pre-commit.com (2.4.0).
