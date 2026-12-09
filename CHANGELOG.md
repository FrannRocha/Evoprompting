# Changelog

Todos los cambios notables en este proyecto serán documentados en este archivo.

## [Unreleased]

### Fixed
- **Frontmatter de `SKILL.md` válido**: la descripción iba sin comillas y contenía `: `, que un parser YAML estricto rechaza (`mapping values are not allowed here`); además medía 1033 caracteres, por encima del límite de 1024 del estándar de Agent Skills (claude.ai rechaza la subida). Ahora va entre comillas y mide 947, con el mismo contenido.
- **`install.sh` con rutas con espacios**: el `command` de la statusLine ahora lleva la ruta entre comillas (`bash "…/statusline.sh"`); antes, un `$HOME` con espacios (p. ej. `C:\Users\Juan Pérez`) dejaba la barra sin funcionar. Las instalaciones previas con la ruta sin comillas se actualizan solas al volver a correr `install.sh`.
- **`statusline.sh` solo acepta notas de 1 a 10**: un `DF=15` ya no se pinta como `15/10` (se muestra `—`); los ceros a la izquierda (`PROMPT=07`) se normalizan.
- **`statusline.sh` con rutas de Windows**: el nombre de la carpeta se corta también por `\`, así que `C:\Users\fran\proj` muestra `proj` y no la ruta completa. La salida ya no interpreta secuencias `\` del nombre de la carpeta.
- **`install.sh` edita `settings.json` sin riesgo**: guarda un respaldo (`settings.json.evoprompting.bak`) antes de tocarlo y escribe de forma atómica. Si el archivo no es JSON válido, ya no aborta con un traceback de Python: explica el problema, no lo modifica y muestra qué agregar a mano. Un `settings.json` vacío se trata como nuevo.
- **Documentación**: typo "evoprompteé" → "evopromptee" en el README; el Ejemplo 3 de `example.md` importa `re`; el Ejemplo 10 ya no escribe `CAMBIOS: ninguno → 2026-07-02 → …` (al primer cambio, `ninguno` se reemplaza por la línea fechada — lo detectó `evo_lint.py`). El Ejemplo 8 (`evaluar`) abre con la línea `📊 Dificultad · Prompt` de §6.1 e incluye el consejo para la próxima iteración que §6.1 exige cuando Prompt ≤ 6; antes usaba el formato viejo.
- **`SKILL.md` §6.1: `evo-score` solo en Claude Code.** La skill pedía escribir `~/.claude/evo-score` en cualquier entorno; en claude.ai u otras herramientas no existe ni hay barra, así que ahora ese paso se omite y basta la línea en el chat.
- **Windows: `python3` de la Microsoft Store.** `install.sh` y el hook de pre-commit tomaban por válido el acceso directo `python3` de la Store (existe, pero falla al ejecutarse) y nunca intentaban `jq`. Ahora buscan un Python 3 que de verdad corra (`python3` o `python`). `evo_lint.py` y `empaquetar.py` ya no se caen con `UnicodeEncodeError` en una consola que no es UTF-8.

### Added
- **`.gitattributes`** que fija fin de línea LF: al clonar en Windows con `core.autocrlf=true`, los `.sh` ya no quedan en CRLF (bash fallaba con `$'\r': command not found`).
- **Validador EVO `tools/evo_lint.py`** (de los planes futuros): revisa los 5 campos y su orden, etiqueta en MAYÚSCULAS, `CAMBIOS` con fechas reales y en orden, tags `VIBE` por migrar, y el frontmatter de `SKILL.md` (YAML válido, `name`, `description` ≤ 1024). `--secciones` exige una EVO por sección `##`; `--estricto` cuenta los avisos como errores. Solo usa la biblioteca estándar de Python (si PyYAML está instalado, lo aprovecha). El modo `auditar` de `SKILL.md` §11 lo corre primero si existe, y `install.sh` lo copia junto con la skill.
- **Pruebas automatizadas** (`bash tests/run.sh`): 19 de `statusline.sh` (rango, colores, CRLF, rutas de Windows), 31 de `install.sh` en un `$HOME` con espacios y acento (instalación nueva, actualización, JSON inválido, sin `python3`, sin `python3` ni `jq`, `--siempre`, `--desinstalar`) y 35 de `evo_lint.py`, incluida la que verifica que el repo pasa su propio validador. Sin dependencias: bash y Python 3. `evo_lint.py` acepta `evo-lint: ignore-file` para saltar archivos con ejemplos rotos a propósito.
- **CI en GitHub Actions** (`.github/workflows/ci.yml`): pruebas en Linux, macOS (bash 3.2 y herramientas BSD) y Windows (Git Bash, como Claude Code), validador EVO en modo estricto sobre todo el repo, `--secciones` sobre `SKILL.md` y shellcheck. Insignia de estado en el README y sección "Desarrollo".
- **Hook de pre-commit** (`hooks/pre-commit`, de los planes futuros): valida con `evo_lint.py` los comentarios EVO de los archivos que vas a commitear y detiene el commit si hay errores; sin validador o sin Python, avisa y deja pasar. `install.sh` lo copia con la skill; 7 pruebas nuevas en un repo git desechable.
- **Nota vieja atenuada en la barra**: `~/.claude/evo-score` es uno solo para todos los proyectos, así que al abrir otro la barra mostraba la nota de una tarea anterior como si fuera actual. Si el archivo tiene más de 12 horas, `statusline.sh` muestra los números en gris y sin color de rango. Se ajusta con `EVO_SCORE_MAX_AGE_MIN` (minutos; `0` = nunca).
- **Empaquetador para claude.ai** (`tools/empaquetar.py`): arma `dist/evoprompting.zip` con la carpeta `evoprompting/` en la raíz, como exige claude.ai (el clon se llama `Evoprompting/` y no sirve tal cual), valida el frontmatter antes y avisa si `description` pasa de 200 caracteres. El README explica cómo subirlo (Customize → Skills → Add → Upload skill).
- **Plantillas de issues y PR** (`.github/`): bug, mejora y pregunta con las etiquetas que menciona `CONTRIBUTING.md`, y un PR con la lista de pruebas y la regla de dogfooding (EVO con `CAMBIOS` fechado en cada bloque tocado).
- **README: cómo actualizar** (`git pull` + volver a correr `install.sh`, que es idempotente y migra la configuración de la barra).
- **`install.sh --desinstalar`**: quita la statusLine de Evoprompting (no toca una ajena), la regla `--siempre` de `~/.claude/CLAUDE.md` y `~/.claude/evo-score`, con respaldo `*.evoprompting.bak` de cada archivo editado.
- **`install.sh --help`** y validación de opciones: una opción desconocida o `--siempre` junto con `--desinstalar` ahora se rechazan con código 2 en vez de ignorarse en silencio.
- **`install.sh` usa `jq` si no hay `python3`** para configurar la barra; antes, sin Python, solo daba instrucciones manuales.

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

- [ ] CLI autónomo (`evoprompting-cli`) para auditar/arreglar sin depender de Claude.
- [ ] Validador de formato EVO en CI/CD.
- [ ] Integración con sistemas de control de versiones (git hooks).
