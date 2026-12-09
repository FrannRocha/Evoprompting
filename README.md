# Evoprompting

[![CI](https://github.com/FrannRocha/Evoprompting/actions/workflows/ci.yml/badge.svg)](https://github.com/FrannRocha/Evoprompting/actions/workflows/ci.yml)

> Los prompts evolucionan como el código: se comentan, se depuran por partes y aprenden de cada error.

**El problema:** cuando usas IA, el primer resultado te da ~70% del trabajo en 10–15 minutos. El otro 30% lo consigues iterando a ciegas y te toma días — el ahorro de tiempo se evapora, o recortas calidad para no iterar.

**La solución:** Evoprompting trata los prompts como código comentado y refactorizable. Cada bloque de instrucción lleva un comentario que explica **qué hace**, **por qué se eligió así**, **de dónde salió**, **qué tan bien funciona** y **su historial de cambios**. Y antes de cada tarea no trivial, el modelo evalúa la dificultad, sus recursos y tu cooperación — con honestidad brutal.

Funciona con **cualquier modelo** que lea instrucciones (Claude, GPT, Gemini, DeepSeek…) y con cualquier herramienta donde escribas prompts. No hay nada que ajustar por modelo: es metodología, no código.

<details>
<summary><b>In English</b></summary>

Evoprompting is a Claude skill (and a plain methodology for any model) that treats prompts like commented, refactorable code. Every instruction block gets an `EVO` comment with five fields — what it does, **why** it was written that way, its **source**, how **effective** it has proven, and a dated **changelog** — so when an output goes wrong you know exactly which block to fix and why it was there. Before any non-trivial task the model rates its difficulty (DF 1–10) and the quality of your request (Prompt 1–10), takes stock of the tools in the session, and, if you say "this is wrong", rebuilds the prompt you *should* have given instead of patching blindly.

- **Install (Claude Code):** `git clone https://github.com/FrannRocha/Evoprompting.git ~/.claude/skills/evoprompting && bash ~/.claude/skills/evoprompting/install.sh` — adds the skill and shows `DF N/10  Prompt M/10` in Claude Code's status line. `install.sh --help` lists the options (`--siempre`, `--desinstalar`).
- **claude.ai / desktop app:** `python3 tools/empaquetar.py` builds `dist/evoprompting.zip`; upload it under **Customize → Skills → Add → Upload skill** (`--corta` packs a 194-character description).
- **Validate without Claude:** `python3 tools/evo_lint.py <paths>` checks every EVO comment (CI-friendly exit codes, `--formato github` annotations, `--arreglar` for mechanical fixes). Also available as a GitHub Action (`uses: FrannRocha/Evoprompting@main`) and a [pre-commit](https://pre-commit.com) hook (`id: evo-lint`).

The skill, the docs and the tool messages are in Spanish; the method works the same in any language.

</details>

## Los 5 pilares

1. **Memoria por bloque** — cada parte del prompt lleva su comentario EVO. Ejemplo: la parte *"eres un arquitecto de IA con 10 años de experiencia"* se anota como `PERSONALIDAD` — sirve para fijar el rol y el nivel del modelo, y si un día falla, sabes exactamente qué tocar.
2. **Ranking de dificultad 1–10** — antes de ejecutar, el modelo puntúa la tarea (¿hay documentación?, ¿es probable resolverla?). Si es 7+, primero mejora tu petición en vez de quemar días iterando.
3. **Inventario de recursos** — ¿qué hay disponible en la sesión? MCPs, control del navegador, control remoto, y otros modelos como agentes: **GPT** para búsquedas web, **DeepSeek** como segunda opinión de bajo costo, **Gemini** para el ecosistema Google. MCP primero; si falla, control directo (siempre con tu permiso).
4. **Evolución dirigida** — si dices "está mal", el modelo no parcha a ciegas: reconstruye *el prompt que le tendrías que haber dado* para que saliera como querías, edita solo el bloque culpable y anota el cambio fechado. El error no se repite.
5. **Honestidad brutal** — si tu petición está mal planteada, te lo dice. Si la tarea es un 9/10 improbable, te lo dice antes de empezar. Si no estás cooperando con las respuestas que necesita, también te lo dice.

## Instalación

### En Claude Code (recomendada: skill + barra integrada)

```bash
git clone https://github.com/FrannRocha/Evoprompting.git ~/.claude/skills/evoprompting
bash ~/.claude/skills/evoprompting/install.sh
```

Eso instala la skill **y** la barra integrada DF/Prompt en la statusline de Claude Code. Reinicia tu sesión y tendrás `/evoprompting` y los chips en la barra. (En Windows, corre los comandos desde Git Bash o WSL.)

**¿Quieres DF/Prompt en TODOS tus proyectos, aunque no usen Evoprompting?**

```bash
bash ~/.claude/skills/evoprompting/install.sh --siempre
```

Agrega una regla global para que Claude califique cada tarea (dificultad + calidad de tu prompt) y actualice la barra siempre — y cuando tu prompt salga flojo (≤ 6), te dice en una línea cómo plantearlo mejor la próxima vez. Útil para iterar mejor en cualquier proyecto.

### Actualizar

```bash
git -C ~/.claude/skills/evoprompting pull
bash ~/.claude/skills/evoprompting/install.sh
```

Volver a correr `install.sh` es seguro: no duplica nada y pone al día la configuración de la barra si cambió (por ejemplo, las instalaciones anteriores a la 2.3.0 reciben la ruta entre comillas). Si usas `--siempre`, agrégalo también aquí.

### Desinstalar

```bash
bash ~/.claude/skills/evoprompting/install.sh --desinstalar
```

Quita la barra de tu `settings.json` (solo si es la de Evoprompting), la regla `--siempre` de `~/.claude/CLAUDE.md` y la calificación guardada. Antes de tocar cada archivo deja un respaldo `*.evoprompting.bak`. La carpeta clonada no se borra: elimínala tú si ya no la quieres. `bash install.sh --help` muestra todas las opciones.

### Solo la skill, sin barra

Clona el repo a `~/.claude/skills/evoprompting` (primer comando de arriba) y no corras `install.sh`. Invócala con `/evoprompting`.

### En claude.ai o la app de escritorio

claude.ai pide un ZIP cuya carpeta raíz se llame igual que el `name` de la skill (`evoprompting`, en minúsculas) — comprimir el clon `Evoprompting/` tal cual no sirve. El repo trae un empaquetador que lo arma bien:

```bash
python3 tools/empaquetar.py     # → dist/evoprompting.zip (SKILL.md, LICENSE y el validador)
```

Luego, en claude.ai: **Customize → Skills → Add → Upload skill**, elige el ZIP y activa la skill en esa misma página. Necesitas tener activada la ejecución de código. (La barra DF/Prompt es solo de Claude Code; en claude.ai la calificación aparece en el chat.)

> La ayuda de claude.ai menciona un máximo de 200 caracteres para `description`, mientras que la especificación de Agent Skills y la documentación para desarrolladores permiten 1024. La de esta skill mide 947. Si la subida la rechaza por eso, empaqueta con `python3 tools/empaquetar.py --corta`: el ZIP lleva una descripción de 194 caracteres y tu clon conserva la completa para Claude Code.

### En otra herramienta

Si no usas Claude Code, copia el contenido de `SKILL.md` a tu system prompt o archivo de reglas (CLAUDE.md, .cursorrules, etc.). El formato de comentarios funciona en cualquier lugar donde escribas prompts.

## Uso rápido

| Comando | Qué hace |
|---|---|
| `/evoprompting anotar` | Comenta el bloque que acabas de crear/editar (automático en proyectos que adoptaron la skill) |
| `/evoprompting auditar <archivo>` | Reporta bloques sin comentario, campos faltantes o historial mal fechado — sin tocar nada |
| `/evoprompting arreglar <archivo>` | Completa y normaliza comentarios; muestra el diff y pide confirmación antes de escribir |
| `/evoprompting evaluar <tarea>` | Dificultad 1–10 con razones + inventario de recursos + vía de ejecución + cooperación |
| `/evoprompting mejorar <petición>` | Reescribe tu petición como un prompt estructurado por partes, cada parte anotada |

### Validar sin Claude: `evo_lint.py`

El modo `auditar` también existe como herramienta independiente: un script de Python (solo biblioteca estándar) que revisa los comentarios EVO de tus archivos — los 5 campos en orden, la etiqueta en MAYÚSCULAS, `CAMBIOS` con fechas reales — y el frontmatter de cualquier `SKILL.md` (YAML válido, `description` ≤ 1024 caracteres).

```bash
python3 ~/.claude/skills/evoprompting/tools/evo_lint.py mi-proyecto/          # todo el proyecto
python3 ~/.claude/skills/evoprompting/tools/evo_lint.py --secciones SKILL.md  # + una EVO por sección ##
```

```
SKILL.md:42: error: [FILTRO] falta el campo FUENTE
prompts/agente.md:7: aviso: tag VIBE (v1): migrar a EVO al editar este bloque, sin borrar su historial
```

Sale con código 1 si hay errores (`--estricto` cuenta también los avisos), así que sirve en CI.

`--arreglar` es el modo `arreglar` para lo mecánico: migra `VIBE` → `EVO` con su línea fechada en `CAMBIOS`, quita el `ninguno` que quedó junto a una fecha y completa `EFECTIVIDAD: sin medir` / `CAMBIOS: ninguno` cuando faltan al final. Primero muestra el diff sin tocar nada; con `--escribir` lo aplica. Lo que pide criterio (un `POR QUÉ` o una `FUENTE` faltantes) lo sigue reportando el validador para que lo completes tú o Claude.

```bash
python3 ~/.claude/skills/evoprompting/tools/evo_lint.py --arreglar prompts/             # ver el diff
python3 ~/.claude/skills/evoprompting/tools/evo_lint.py --arreglar --escribir prompts/  # aplicarlo
```

Una línea con `evo-lint: ignore` se salta; un archivo con `evo-lint: ignore-file` en sus primeras 5 líneas, también.

Para validar en cada commit de un proyecto, copia el hook de pre-commit (desde la raíz del proyecto):

```bash
cp ~/.claude/skills/evoprompting/hooks/pre-commit .git/hooks/pre-commit && chmod +x .git/hooks/pre-commit
```

Si un comentario EVO de lo que vas a commitear está roto, el commit se detiene y te dice qué falta. Revisa la versión en staging —la que de verdad entra al commit—, así que arreglar un archivo sin volver a hacer `git add` no basta (`git commit --no-verify` lo salta una vez). Si no encuentra el validador o Python, avisa y deja pasar el commit.

**Con [pre-commit](https://pre-commit.com)**, en el `.pre-commit-config.yaml` del proyecto:

```yaml
repos:
  - repo: https://github.com/FrannRocha/Evoprompting
    rev: main  # mejor: fija un commit o una versión
    hooks:
      - id: evo-lint
```

**En GitHub Actions**, la Action del repo marca cada error junto a su línea en el PR:

```yaml
      - uses: actions/checkout@v4
      - uses: FrannRocha/Evoprompting@main  # mejor: fija un commit o una versión
        with:
          rutas: "."              # archivos o carpetas separados por espacios; admite prompts/*.md
          estricto: "false"       # "true": los avisos también fallan
          secciones: ""           # p. ej. "SKILL.md": exige una EVO por sección ##
```

Fuera de la Action, `--formato github` da esas mismas anotaciones (`::error file=…,line=…::…`).

## El formato del comentario

Justo **debajo** de cada bloque, con 5 campos:

```
EVO · <ETIQUETA>: <qué hace> · POR QUÉ: <razón / resultado esperado> · FUENTE: <origen> · EFECTIVIDAD: <medida concreta o "sin medir"> · CAMBIOS: <líneas AAAA-MM-DD → cambio y razón>
```

| Campo | Ejemplo | Notas |
|-------|---------|-------|
| **ETIQUETA** | PERSONALIDAD, FILTRO, ROUTER, SALIDA | 1–2 palabras que nombren el rol del bloque |
| **POR QUÉ** | "fija el nivel con el que trabaja el modelo" | la razón de diseño; qué se perdería si se quita |
| **FUENTE** | "propio", "docs de X", "internet" | trazabilidad |
| **EFECTIVIDAD** | "sin medir", "probada: descartó scams" | inicia en `sin medir`; se actualiza con evidencia |
| **CAMBIOS** | "ninguno" o "2026-07-02 → fix del filtro" | cada edición agrega una línea fechada; el historial **nunca se borra** |

## Sintaxis por tipo de archivo

Elige la sintaxis del lenguaje para que el comentario no rompa ni se ejecute:

| Tipo | Sintaxis |
|------|----------|
| Markdown, HTML, XML, SVG | `<!-- EVO · ... -->` |
| YAML, TOML, shell, Python, Ruby | `# EVO · ...` |
| JS, TS, CSS, Java, Go, Rust | `// EVO · ...` o `/* EVO · ... */` |
| JSX / TSX | lógica → `// ...`; dentro del `return` → `{/* EVO · ... */}` |
| SQL | `-- EVO · ...` |
| JSON estricto, `.env` | archivo compañero `<archivo>.evo.md` |
| Sin comentarios seguros | archivo compañero `<archivo>.evo.md` |

## Cuándo sí y cuándo no

✅ **SÍ** — instrucciones internas para IA: SKILL.md, system prompts, reglas de CLAUDE.md, prompts de agentes y herramientas.

❌ **NO** — entregables que ve el cliente: landing HTML, README publicado, UI, correos. Si el archivo es algo que publicas o entregas, **no lleva EVO**, aunque su lenguaje lo permita.

*Criterio:* ¿Es un entregable final? → No. ¿Es instrucción interna de IA? → Sí.

## El loop de evolución

1. **Evalúa** antes de ejecutar: dificultad 1–10, recursos, entorno, cooperación.
2. **Anota** cada bloque de prompt con su comentario EVO.
3. Cuando algo falle, **reconstruye** el prompt que sí habría funcionado ("¿qué me tendrían que haber pedido para hacerlo tal cual?").
4. **Edita solo el bloque culpable** y agrega la línea fechada a su historial.

Así el prompt mejora con cada iteración en minutos, no en días — y la calidad no se sacrifica por el tiempo.

## Adoptar Evoprompting en un proyecto

Agrega a tu `CLAUDE.md` o `SKILL.md`:

```markdown
**Evoprompting activo en este proyecto.** En todo prompt/instrucción interna que la IA lee
(no en entregables que ve el cliente), agrega debajo de cada bloque:

`EVO · ETIQUETA: qué hace · POR QUÉ: razón / resultado · FUENTE: de dónde salió · EFECTIVIDAD: sin medir · CAMBIOS: AAAA-MM-DD → qué cambió`

Al editar un bloque, agrega una línea fechada a `CAMBIOS` y nunca borres el historial.
Ante feedback negativo, reconstruye el prompt que sí habría funcionado y edita solo el
bloque culpable. Detalle: skill `evoprompting`.
```

Eso activa el automatismo **solo en ese proyecto**, sin sobre-activarlo en los demás.

## La calificación DF/Prompt

Cada vez que Claude evalúa una tarea con Evoprompting, su respuesta abre con esta línea — la ves directo en el chat, igual que ves los contadores de GitHub:

**📊 Dificultad: 6/10 · Prompt: 7/10**

- **Dificultad (DF)** — qué tan difícil es la tarea (¿hay documentación?, ¿qué probabilidad hay de resolverla con los recursos de la sesión?).
- **Prompt** — qué tan bien planteada estaba tu petición (claridad, contexto, restricciones). Sube si dejas que Claude la evopromptee antes de ejecutar. Si sale ≤ 6, Claude te dice en una línea cómo plantearla mejor para la siguiente iteración.

Si el trabajo termina en un pull request, la misma calificación se repite al final del título del PR y al inicio de su descripción.

### La barra integrada a la UI (statusline)

Con `install.sh`, DF y Prompt también aparecen como **chips nativos en la barra inferior de Claude Code**, con color según el valor (DF alto = rojo, prompt bien planteado = verde):

```
Evoprompting  DF 5/10  Prompt 9/10
```

Funciona así: cada vez que Claude califica, escribe las notas en `~/.claude/evo-score`, y el `statusline.sh` del repo las pinta en la barra. Es la statusline oficial de Claude Code — totalmente integrada, sin hacks. Aplica en la CLI y la app de escritorio (la web no tiene statusline).

Como `evo-score` es uno solo para todos tus proyectos, una nota de hace más de 12 horas se muestra **en gris y sin color**: sigue a la vista, pero no se confunde con la tarea actual. Para cambiar ese plazo, antepón la variable al comando de la statusLine en `settings.json`, p. ej. `EVO_SCORE_MAX_AGE_MIN=60 bash "…/statusline.sh"` (en minutos; `0` = nunca atenuar).

## Ejemplos reales

### Caso 1: en un prompt (el caso principal)

Un prompt anotado por partes. La parte de personalidad, versión 1:

```markdown
Eres un arquitecto de IA con 10 años de experiencia.
<!-- EVO · PERSONALIDAD: fija el rol y el nivel con el que trabaja el modelo. POR QUÉ: sin esto las respuestas salen genéricas, de nivel principiante. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->
```

El usuario da feedback: *"las respuestas salen muy teóricas, yo quiero pasos que pueda seguir"*. Evoprompting no parcha a ciegas — reconstruye el prompt que sí habría funcionado y edita **solo el bloque culpable**, dejando el porqué en el historial:

```markdown
Eres un arquitecto de IA con 10 años de experiencia implementando sistemas en producción; siempre respondes con pasos accionables, no con teoría.
<!-- EVO · PERSONALIDAD: fija rol, nivel y estilo ACCIONABLE. POR QUÉ: el rol solo daba respuestas teóricas; "en producción + pasos accionables" fuerza salidas ejecutables. FUENTE: feedback del usuario 2026-07-02. EFECTIVIDAD: falló v1 (teórica); v2 en prueba. CAMBIOS: 2026-07-02 → +"en producción" y "pasos accionables": el usuario quería instrucciones, no teoría. -->
```

El prompt evolucionó, el error quedó documentado y no se repite. Eso es Evoprompting.

### Caso 2: en código

El mismo formato funciona en cualquier lenguaje — aquí, lógica escrita por IA en Python:

```python
def filter_scams(listings):
    """Remove known phishing/scam patterns."""
    # EVO · FILTRO: bloquea URLs sospechosas y palabras clave de scam en título. POR QUÉ: redacción "garantía 100%" y URLs acortadas son marca de estafa; descartar evita reportes falsos. FUENTE: propio. EFECTIVIDAD: probada — descartó 8 scams en testing. CAMBIOS: 2026-06-27 → añadido "garantía" tras falso positivo; 2026-06-28 → mejorada regex de URLs.
    return [x for x in listings if not any(bad in x for bad in SCAM_PATTERNS)]
```

Más ejemplos (Markdown, YAML, JSX, SQL, JSON, evaluación de tareas) en [`example.md`](example.md).

## FAQ

**P: ¿Los comentarios EVO son invisibles a la IA?**
R: No, y esa es la idea. El modelo lee los comentarios — son su memoria de mantenimiento, para que entienda por qué el prompt está escrito así y dónde está parado.

**P: ¿Tenía otro nombre antes?**
R: Sí — la v1 se llamó VIBE. Los comentarios `VIBE · ...` en proyectos existentes son el mismo formato con el tag viejo: se leen igual y se migran a `EVO` al editarlos, sin borrar su historial.

**P: ¿Puedo usarlo con otras herramientas (OpenAI API, Cursor, LangChain, etc.)?**
R: Sí. La metodología es agnóstica — solo adapta la sintaxis de comentario al lenguaje.

**P: ¿Y si mi prompt es una sola línea?**
R: Una línea todavía es un bloque. Comenta debajo. Si es *muy* chica, quizá un archivo compañero `.evo.md` sea más limpio.

## Desarrollo

Todo corre con bash y Python 3, sin instalar nada:

```bash
bash tests/run.sh                                # pruebas de la barra, el instalador, el hook, la Action y los scripts de Python
python3 tools/evo_lint.py --estricto .           # el repo se audita a sí mismo
python3 tools/evo_lint.py --secciones SKILL.md   # cada sección de la skill lleva su EVO
```

GitHub Actions corre lo mismo en cada push (Linux, macOS y Windows con Git Bash, más shellcheck). Detalles en [`CONTRIBUTING.md`](CONTRIBUTING.md).

## Licencia

MIT — úsalo, cópialo, remixalo como quieras.

## Créditos

Idea original: Francisco (2026-06-25), nacida de la práctica de dejar comentarios en el código para que la IA sepa qué es cada cosa, para qué sirve y dónde está parada — aplicada a los prompts mismos.
