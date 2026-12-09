#!/usr/bin/env python3
"""Validador de comentarios EVO — el modo `auditar` de Evoprompting sin depender de un modelo.

Revisa que cada comentario `EVO · ETIQUETA: … · POR QUÉ: … · FUENTE: … · EFECTIVIDAD: … · CAMBIOS: …`
tenga los cinco campos en orden, una etiqueta en MAYÚSCULAS y un historial de CAMBIOS fechado
(AAAA-MM-DD, fechas reales). En archivos SKILL.md valida además el frontmatter (YAML legible,
`name` y `description` dentro de los límites del estándar de Agent Skills).

Uso:
    python3 tools/evo_lint.py [opciones] [archivo o carpeta ...]

Opciones:
    --secciones   en Markdown, exige que cada sección `##` tenga al menos un comentario EVO
                  (en ella o en sus subsecciones).
    --estricto    trata las advertencias como errores.
    -q, --quieto  no imprime el resumen final.
    --arreglar    muestra (como diff) los arreglos mecánicos que haría, sin escribir nada:
                  migrar VIBE → EVO con su línea fechada en CAMBIOS, quitar el "ninguno" que
                  quedó junto a una fecha y completar EFECTIVIDAD/CAMBIOS cuando faltan.
                  Lo que pide criterio (un POR QUÉ o una FUENTE faltantes) solo se reporta.
    --escribir    con --arreglar, aplica esos arreglos a los archivos.
    --formato F   texto (por defecto) o github: anotaciones ::error/::warning que GitHub Actions
                  muestra junto a la línea en el PR.

Un comentario cuenta si va al inicio de la línea o justo después de abrir un comentario
(`<!--`, `#`, `//`, `--`, `/*`, `{/*`); las menciones en prosa o en `código` se ignoran, igual que
cualquier línea que contenga `evo-lint: ignore`. Un archivo con `evo-lint: ignore-file` en sus
primeras 5 líneas se salta completo (útil para pruebas con ejemplos rotos a propósito).

Salida: una línea por hallazgo, `archivo:línea: error|aviso: mensaje`.
Código de salida: 0 sin errores, 1 con errores, 2 por uso incorrecto.
"""

import argparse
import datetime
import difflib
import os
import re
import sys

# EVO · LINT: reglas del validador (campos, orden, etiqueta, fechas, frontmatter). POR QUÉ: el CHANGELOG prometía un "validador de formato EVO en CI/CD" y un CLI para auditar sin depender de Claude; con esto el formato de SKILL.md §3 se verifica en cada push y el modo `auditar` funciona en cualquier máquina con Python. FUENTE: SKILL.md §3 y §11 + planes futuros del CHANGELOG. EFECTIVIDAD: sin medir. CAMBIOS: 2026-12-09 → creado.

FIELDS = ("POR QUÉ", "FUENTE", "EFECTIVIDAD", "CAMBIOS")
TAGS = ("EVO", "VIBE")
UPPER = "A-ZÁÉÍÓÚÑÜ"
LABEL_RE = re.compile(r"^[%s][%s0-9_-]*( [%s0-9_-]+)?$" % (UPPER, UPPER, UPPER))
CANDIDATE_RE = re.compile(r"\b(EVO|VIBE) · ([^:\n·`]{1,40}):")
DATE_RE = re.compile(r"\b(\d{4})-(\d{2})-(\d{2})\b")
TEMPLATE_LABELS = {"ETIQUETA", "<ETIQUETA>"}

TEXT_EXTENSIONS = {
    ".md", ".markdown", ".mdx", ".txt", ".html", ".htm", ".xml", ".svg", ".vue",
    ".py", ".rb", ".sh", ".bash", ".zsh", ".yaml", ".yml", ".toml",
    ".js", ".mjs", ".cjs", ".ts", ".jsx", ".tsx", ".css", ".scss",
    ".java", ".c", ".h", ".cpp", ".hpp", ".go", ".rs", ".sql",
}
TEXT_NAMES = {"Dockerfile", "Makefile", "CLAUDE.md", ".cursorrules"}
# Carpetas generadas o de dependencias: no son tuyas y pueden tener miles de archivos.
SKIP_DIRS = {
    ".git", ".hg", ".svn", "node_modules", "venv", ".venv", "__pycache__", "dist", "build",
    ".tox", ".nox", ".mypy_cache", ".pytest_cache", ".ruff_cache", ".next", ".nuxt", ".cache",
}
LINE_PREFIXES = ("#", "//", "--")
# Un comentario EVO va al inicio de la línea (archivo compañero .evo.md) o justo después de la
# apertura de un comentario. Así no cuentan las menciones en prosa ni en `código en línea`.
OPENERS = ("<!--", "#", "//", "--", "/*", "{/*", "*")
IGNORE_PRAGMA = "evo-lint: ignore"
IGNORE_FILE_PRAGMA = "evo-lint: ignore-file"  # en las primeras 5 líneas: se salta el archivo


class Finding:
    def __init__(self, path, line, level, message):
        self.path, self.line, self.level, self.message = path, line, level, message

    def __str__(self):
        return "%s:%d: %s: %s" % (self.path, self.line, self.level, self.message)

    def github(self):
        """Comando de anotación de GitHub Actions (https://docs.github.com/actions, workflow commands)."""
        def escape(value, prop=False):
            value = value.replace("%", "%25").replace("\r", "%0D").replace("\n", "%0A")
            return value.replace(":", "%3A").replace(",", "%2C") if prop else value
        kind = "error" if self.level == "error" else "warning"
        try:
            path = os.path.relpath(self.path)
        except ValueError:  # Windows: otra unidad
            path = self.path
        path = path.replace(os.sep, "/")
        return "::%s file=%s,line=%d,title=EVO::%s" % (kind, escape(path, True), self.line, escape(self.message))


def comment_text(lines, index, start_col):
    """Devuelve el texto completo de un comentario EVO que empieza en lines[index][start_col:].

    Sigue el comentario a líneas siguientes si es de bloque (<!-- -->, /* */) o si continúa
    con el mismo prefijo de línea (#, //, --). Quita los delimitadores de cierre.
    """
    line = lines[index]
    before = line[:start_col]
    text = line[start_col:]
    closers = []
    if "<!--" in before and "-->" not in before.split("<!--")[-1]:
        closers.append("-->")
    if "/*" in before and "*/" not in before.split("/*")[-1]:
        closers.append("*/")

    if closers:
        j = index
        while not any(c in text for c in closers) and j + 1 < len(lines):
            j += 1
            text += " " + lines[j].strip()
        for closer in closers:
            pos = text.find(closer)
            if pos != -1:
                text = text[:pos]
    else:
        prefix = next((p for p in LINE_PREFIXES if before.strip().endswith(p)), None)
        j = index
        while prefix and j + 1 < len(lines):
            nxt = lines[j + 1].strip()
            if not nxt.startswith(prefix) or CANDIDATE_RE.search(nxt):
                break
            j += 1
            text += " " + nxt[len(prefix):].strip()
    return text.strip().rstrip("}").strip()


def check_dates(text, path, lineno, today):
    findings = []
    previous = None
    for match in DATE_RE.finditer(text):
        try:
            date = datetime.date(int(match.group(1)), int(match.group(2)), int(match.group(3)))
        except ValueError:
            findings.append(Finding(path, lineno, "error", "fecha imposible en CAMBIOS: %s" % match.group(0)))
            continue
        if date > today:
            findings.append(Finding(path, lineno, "aviso", "fecha futura en CAMBIOS: %s" % match.group(0)))
        if previous and date < previous:
            findings.append(Finding(path, lineno, "aviso",
                                    "CAMBIOS fuera de orden: %s va después de %s" % (date, previous)))
        previous = date
    return findings


def check_comment(text, path, lineno, today):
    """Valida un comentario EVO ya extraído. Devuelve (etiqueta, hallazgos); etiqueta None = plantilla."""
    match = CANDIDATE_RE.match(text)
    tag, label = match.group(1), match.group(2).strip()
    if label in TEMPLATE_LABELS or "<" in label or "..." in label or "…" in label:
        return None, []

    findings = []
    if tag == "VIBE":
        findings.append(Finding(path, lineno, "aviso",
                                "tag VIBE (v1): migrar a EVO al editar este bloque, sin borrar su historial"))
    if not LABEL_RE.match(label):
        findings.append(Finding(path, lineno, "error",
                                "etiqueta \"%s\": deben ser 1–2 palabras en MAYÚSCULAS" % label))

    body = text[match.end():]
    positions = {}
    for field in FIELDS:
        found = re.search(r"(?<![%s])%s:" % (UPPER, re.escape(field)), body)
        if found:
            positions[field] = found
        else:
            findings.append(Finding(path, lineno, "error", "[%s] falta el campo %s" % (label, field)))
    present = [f for f in FIELDS if f in positions]
    ordered = sorted(present, key=lambda f: positions[f].start())
    if present != ordered:
        findings.append(Finding(path, lineno, "error",
                                "[%s] campos fuera de orden: %s (esperado: %s)"
                                % (label, ", ".join(ordered), ", ".join(present))))

    # Valor de cada campo: desde su etiqueta hasta la siguiente (en el orden en que aparecen).
    values = {}
    for n, field in enumerate(ordered):
        stop = positions[ordered[n + 1]].start() if n + 1 < len(ordered) else len(body)
        values[field] = body[positions[field].end():stop].strip(" ·.;,—-")

    what = body[:positions[ordered[0]].start()] if ordered else body
    if not what.strip(" ·.;,—-"):
        findings.append(Finding(path, lineno, "error", "[%s] falta decir qué hace el bloque" % label))
    for field in ("POR QUÉ", "FUENTE"):
        if field in values and not values[field]:
            findings.append(Finding(path, lineno, "error", "[%s] %s vacío" % (label, field)))
    if "EFECTIVIDAD" in values and not values["EFECTIVIDAD"]:
        findings.append(Finding(path, lineno, "error",
                                "[%s] EFECTIVIDAD vacía (valor inicial válido: \"sin medir\")" % label))

    if "CAMBIOS" in values:
        changes = values["CAMBIOS"]
        has_dates = bool(DATE_RE.search(changes))
        if not changes:
            findings.append(Finding(path, lineno, "error", "[%s] CAMBIOS vacío (usa \"ninguno\")" % label))
        elif changes.lower().startswith("ninguno"):
            if has_dates:
                findings.append(Finding(path, lineno, "aviso",
                                        "[%s] CAMBIOS dice \"ninguno\" y además tiene fechas: "
                                        "al primer cambio, \"ninguno\" se reemplaza" % label))
        elif not has_dates:
            findings.append(Finding(path, lineno, "error",
                                    "[%s] CAMBIOS sin fecha AAAA-MM-DD (o \"ninguno\")" % label))
        findings.extend(check_dates(changes, path, lineno, today))
    return label, findings


def unquote_yaml(value):
    value = value.strip()
    if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
        inner = value[1:-1]
        return inner.replace("''", "'") if value[0] == "'" else inner.replace('\\"', '"')
    return value


def check_frontmatter(lines, path):
    """Valida el frontmatter de un SKILL.md con reglas del estándar de Agent Skills."""
    findings = []
    if not lines or lines[0].strip() != "---":
        return [Finding(path, 1, "error", "SKILL.md sin frontmatter (debe empezar con ---)")]
    try:
        end = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
    except StopIteration:
        return [Finding(path, 1, "error", "frontmatter sin cierre ---")]

    raw = "\n".join(lines[1:end])
    data = None
    try:
        import yaml  # opcional: si está, valida con un parser YAML real
        try:
            data = yaml.safe_load(raw)
        except yaml.YAMLError as exc:
            mark = getattr(exc, "problem_mark", None)
            line = mark.line + 2 if mark else 1
            return [Finding(path, line, "error", "frontmatter no es YAML válido: %s"
                            % getattr(exc, "problem", exc))]
        if not isinstance(data, dict):
            return [Finding(path, 2, "error", "el frontmatter debe ser un mapa clave: valor")]
    except ImportError:
        data = {}
        for i in range(1, end):
            line = lines[i]
            if not line.strip() or line.lstrip().startswith("#") or line.startswith((" ", "\t")):
                continue
            key, sep, value = line.partition(":")
            if not sep:
                findings.append(Finding(path, i + 1, "error", "línea de frontmatter sin \"clave:\""))
                continue
            value = value.strip()
            if value and value[0] not in "\"'>|" and (": " in value or " #" in value):
                findings.append(Finding(path, i + 1, "error",
                                        "valor de \"%s\" contiene \": \" o \" #\" sin comillas: "
                                        "YAML estricto no lo acepta" % key.strip()))
            data[key.strip()] = unquote_yaml(value)

    lineno = {}
    for i in range(1, end):
        key = lines[i].partition(":")[0].strip()
        lineno.setdefault(key, i + 1)
    name = data.get("name")
    description = data.get("description")
    if not name:
        findings.append(Finding(path, 2, "error", "falta \"name\" en el frontmatter"))
    elif not re.match(r"^[a-z0-9]+(-[a-z0-9]+)*$", str(name)) or len(str(name)) > 64:
        findings.append(Finding(path, lineno.get("name", 2), "error",
                                "name \"%s\": solo minúsculas, números y guiones, máximo 64" % name))
    if not description:
        findings.append(Finding(path, 2, "error", "falta \"description\" en el frontmatter"))
    elif len(str(description)) > 1024:
        findings.append(Finding(path, lineno.get("description", 2), "error",
                                "description mide %d caracteres (máximo 1024)" % len(str(description))))
    return findings


def check_sections(lines, path, evo_lines):
    """En Markdown, cada sección ## debe tener al menos un EVO (en ella o en sus subsecciones)."""
    findings = []
    in_fence = False
    headers = []
    for i, line in enumerate(lines):
        if line.lstrip().startswith("```"):
            in_fence = not in_fence
        elif not in_fence and re.match(r"^## ", line):
            headers.append(i)
    for n, start in enumerate(headers):
        end = headers[n + 1] if n + 1 < len(headers) else len(lines)
        if not any(start <= e < end for e in evo_lines):
            findings.append(Finding(path, start + 1, "error",
                                    "sección sin comentario EVO: %s" % lines[start].strip()))
    return findings


def lint_file(path, sections=False, today=None):
    today = today or datetime.date.today()
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.read().splitlines()
    except UnicodeDecodeError:
        return [], 0
    if any(IGNORE_FILE_PRAGMA in line for line in lines[:5]):
        return [], 0
    findings = []
    if os.path.basename(path) == "SKILL.md":
        findings.extend(check_frontmatter(lines, path))

    evo_lines = []
    count = 0
    for i, line in enumerate(lines):
        if IGNORE_PRAGMA in line:
            continue
        for match in CANDIDATE_RE.finditer(line):
            before = line[:match.start()].rstrip()
            if before and not before.endswith(OPENERS):
                continue
            text = comment_text(lines, i, match.start())
            label, problems = check_comment(text, path, i + 1, today)
            if label is None:
                continue
            count += 1
            evo_lines.append(i)
            findings.extend(problems)

    if sections and path.endswith((".md", ".markdown", ".mdx")):
        findings.extend(check_sections(lines, path, evo_lines))
    return findings, count


# EVO · ARREGLAR: arreglos mecánicos del modo `arreglar` (VIBE→EVO, "ninguno" junto a fechas, EFECTIVIDAD/CAMBIOS faltantes al final), con diff y escritura solo con --escribir. POR QUÉ: son correcciones que no piden criterio y repetirlas a mano en cada archivo es justo la fricción que Evoprompting quiere quitar; el gate replica el de `arreglar` en SKILL.md §11 (mostrar diff, confirmar antes de escribir). Solo toca comentarios de una línea: en uno de varias líneas, reescribir a ciegas podría romper el formato. FUENTE: planes futuros del CHANGELOG ("CLI para auditar/arreglar sin depender de Claude"). EFECTIVIDAD: sin medir. CAMBIOS: 2026-12-09 → creado.
CLOSERS = {"<!--": "-->", "/*": "*/", "{/*": "*/"}


def comment_span(lines, index, match):
    """(inicio, fin) del comentario de una sola línea que empieza en match, o None si abarca varias."""
    line = lines[index]
    before = line[:match.start()].rstrip()
    opener = next((o for o in ("{/*", "<!--", "/*") if before.endswith(o)), None)
    if opener:
        end = line.find(CLOSERS[opener], match.end())
        return (match.start(), end) if end != -1 else None
    prefix = next((p for p in LINE_PREFIXES if before.endswith(p)), None)
    if prefix and index + 1 < len(lines):
        nxt = lines[index + 1].strip()
        if nxt.startswith(prefix) and not CANDIDATE_RE.search(nxt):
            return None
    return (match.start(), len(line))


def fix_comment(segment, today):
    """Aplica los arreglos mecánicos a un comentario de una línea. Devuelve (texto, descripciones)."""
    body = segment.rstrip()
    tail = segment[len(body):]
    notes = []
    match = CANDIDATE_RE.match(body)
    label = match.group(2).strip()

    def find(field, text):
        return re.search(r"(?<![%s])%s:" % (UPPER, re.escape(field)), text)

    # "ninguno" que quedó delante de la primera fecha.
    cambios = find("CAMBIOS", body)
    if cambios:
        value = body[cambios.end():]
        cleaned = re.sub(r"^(\s*)ninguno[\s.;,]*(?:→\s*)?(?=\d{4}-\d{2}-\d{2})", r"\1", value, flags=re.I)
        if cleaned != value:
            body = body[:cambios.end()] + cleaned
            notes.append("[%s] quitado \"ninguno\" junto a una fecha en CAMBIOS" % label)

    # EFECTIVIDAD y CAMBIOS faltantes (solo si los campos presentes ya están en orden).
    if all(find(f, body) for f in ("POR QUÉ", "FUENTE")):
        efectividad, cambios = find("EFECTIVIDAD", body), find("CAMBIOS", body)
        sep = "" if body.endswith((".", "·")) else "."
        if not efectividad and not cambios:
            body += "%s EFECTIVIDAD: sin medir. CAMBIOS: ninguno." % sep
            notes.append("[%s] agregados EFECTIVIDAD: sin medir y CAMBIOS: ninguno" % label)
        elif not efectividad and cambios:
            body = body[:cambios.start()] + "EFECTIVIDAD: sin medir. " + body[cambios.start():]
            notes.append("[%s] agregado EFECTIVIDAD: sin medir" % label)
        elif efectividad and not cambios and efectividad.start() > find("FUENTE", body).start():
            body += "%s CAMBIOS: ninguno." % sep
            notes.append("[%s] agregado CAMBIOS: ninguno" % label)

    # Migración VIBE → EVO con su línea fechada.
    if match.group(1) == "VIBE":
        body = "EVO" + body[len("VIBE"):]
        line = "%s → tag VIBE→EVO (migración del formato v1)." % today.isoformat()
        cambios = find("CAMBIOS", body)
        if cambios:
            value = body[cambios.end():].strip()
            if value.lower().rstrip(" .;,") == "ninguno":
                body = body[:cambios.end()] + " " + line
            else:
                sep = "" if value.endswith(".") else "."
                body = body.rstrip() + "%s %s" % (sep, line)
        notes.append("[%s] tag VIBE → EVO, con su línea en CAMBIOS" % label)
    return body + tail, notes


def fix_file(path, today=None):
    """Devuelve (texto original, texto arreglado, descripciones) sin escribir nada."""
    today = today or datetime.date.today()
    with open(path, encoding="utf-8", newline="") as f:
        original = f.read()
    lines = original.split("\n")
    if any(IGNORE_FILE_PRAGMA in line for line in lines[:5]):
        return original, original, []
    notes = []
    for i, line in enumerate(lines):
        if IGNORE_PRAGMA in line:
            continue
        for match in reversed(list(CANDIDATE_RE.finditer(line))):
            before = line[:match.start()].rstrip()
            if before and not before.endswith(OPENERS):
                continue
            label, _ = check_comment(comment_text(lines, i, match.start()), path, i + 1, today)
            if label is None:
                continue
            span = comment_span(lines, i, match)
            if span is None:
                continue
            fixed, found = fix_comment(line[span[0]:span[1]], today)
            if found:
                line = line[:span[0]] + fixed + line[span[1]:]
                notes.extend("%s:%d: %s" % (path, i + 1, n) for n in found)
        lines[i] = line
    return original, "\n".join(lines), notes


def iter_files(targets):
    for target in targets:
        if os.path.isdir(target):
            for root, dirs, files in os.walk(target):
                dirs[:] = sorted(d for d in dirs if d not in SKIP_DIRS)
                for name in sorted(files):
                    ext = os.path.splitext(name)[1].lower()
                    if ext in TEXT_EXTENSIONS or name in TEXT_NAMES:
                        yield os.path.join(root, name)
        else:
            yield target


def run_fix(args):
    changed = 0
    total = 0
    for path in iter_files(args.paths):
        try:
            original, fixed, notes = fix_file(path)
        except UnicodeDecodeError:
            continue
        if not notes:
            continue
        changed += 1
        total += len(notes)
        for note in notes:
            print(note, file=sys.stderr)
        if args.escribir:
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(fixed)
        else:
            sys.stdout.writelines(difflib.unified_diff(
                original.splitlines(True), fixed.splitlines(True), path, path + " (arreglado)"))
    if not args.quieto:
        if not total:
            print("Nada que arreglar de forma mecánica.", file=sys.stderr)
        elif args.escribir:
            print("✓ %d arreglo(s) escritos en %d archivo(s). Corre el validador para ver lo que pide criterio."
                  % (total, changed), file=sys.stderr)
        else:
            print("%d arreglo(s) en %d archivo(s). Revisa el diff y vuelve a correr con --escribir para aplicarlos."
                  % (total, changed), file=sys.stderr)
    return 0


def main(argv=None):
    # En Windows la consola o una tubería pueden no ser UTF-8: mejor "?" que UnicodeEncodeError.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    parser = argparse.ArgumentParser(
        prog="evo_lint.py",
        description="Valida comentarios EVO (Evoprompting) y el frontmatter de SKILL.md.")
    parser.add_argument("paths", nargs="*", default=["."], help="archivos o carpetas (por defecto: .)")
    parser.add_argument("--secciones", action="store_true",
                        help="en Markdown, exige un comentario EVO por sección ##")
    parser.add_argument("--estricto", action="store_true", help="las advertencias cuentan como errores")
    parser.add_argument("-q", "--quieto", action="store_true", help="sin resumen final")
    parser.add_argument("--arreglar", action="store_true",
                        help="muestra como diff los arreglos mecánicos, sin escribir")
    parser.add_argument("--escribir", action="store_true", help="con --arreglar, aplica los arreglos")
    parser.add_argument("--formato", choices=("texto", "github"), default="texto",
                        help="texto (por defecto) o github: anotaciones para GitHub Actions")
    args = parser.parse_args(argv)
    if args.formato == "github" and hasattr(sys.stdout, "reconfigure"):
        # GitHub lee los comandos ::error como UTF-8; en Windows la tubería sería cp1252 ("secci�n").
        sys.stdout.reconfigure(encoding="utf-8")

    missing = [p for p in args.paths if not os.path.exists(p)]
    if missing:
        parser.error("no existe: %s" % ", ".join(missing))
    if args.escribir and not args.arreglar:
        parser.error("--escribir solo va con --arreglar")
    if args.arreglar:
        return run_fix(args)

    all_findings = []
    total = 0
    files = 0
    for path in iter_files(args.paths):
        findings, count = lint_file(path, sections=args.secciones)
        files += 1
        total += count
        all_findings.extend(findings)

    for finding in all_findings:
        print(finding.github() if args.formato == "github" else finding)
    errors = sum(1 for f in all_findings if f.level == "error")
    warnings = len(all_findings) - errors
    if not args.quieto:
        print("%d comentario(s) EVO en %d archivo(s): %d error(es), %d aviso(s)."
              % (total, files, errors, warnings), file=sys.stderr)
    if errors or (args.estricto and warnings):
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
