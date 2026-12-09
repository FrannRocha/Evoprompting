#!/usr/bin/env python3
"""Empaqueta la skill para subirla a claude.ai (o a la app de escritorio).

Crea dist/<name>.zip con la carpeta <name>/ en la raíz — claude.ai exige que la carpeta
se llame igual que el campo `name` de SKILL.md, y el clon del repo se llama "Evoprompting",
así que comprimir el clon tal cual no sirve. Antes de empaquetar valida el frontmatter con
evo_lint.py y avisa si `description` pasa de 200 caracteres (el límite que menciona la
ayuda de claude.ai; la especificación de Agent Skills permite 1024).

Uso:
    python3 tools/empaquetar.py [--salida CARPETA] [--corta]

--corta usa dentro del ZIP una descripción de 200 caracteres o menos (DESCRIPCION_CORTA), por si
claude.ai rechaza la completa. El SKILL.md del repo no cambia: Claude Code sigue usando la larga,
que da más contexto para decidir cuándo activar la skill.
"""

import argparse
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import evo_lint  # noqa: E402

# Archivos que viajan en el ZIP, relativos a la raíz del repo. statusline.sh e install.sh
# no van: son de Claude Code, no de claude.ai.
FILES = ("SKILL.md", "LICENSE", "tools/evo_lint.py")
CLAUDE_AI_DESCRIPTION_LIMIT = 200
DESCRIPCION_CORTA = (
    "Evoprompting: anota cada bloque de prompt con un comentario EVO (qué hace, por qué, fuente, "
    "efectividad, cambios), califica la dificultad 1–10 antes de ejecutar y mejora la petición del usuario."
)


def frontmatter(path):
    with open(path, encoding="utf-8") as f:
        lines = f.read().splitlines()
    end = next(i for i in range(1, len(lines)) if lines[i].strip() == "---")
    data = {}
    for line in lines[1:end]:
        key, sep, value = line.partition(":")
        if sep and not line.startswith((" ", "\t")):
            data[key.strip()] = evo_lint.unquote_yaml(value)
    return data


def build(output_dir, short=False):
    skill = os.path.join(REPO, "SKILL.md")
    findings, _ = evo_lint.lint_file(skill)
    errors = [f for f in findings if f.level == "error"]
    if errors:
        for finding in errors:
            print(finding, file=sys.stderr)
        raise SystemExit("✗ SKILL.md tiene errores; corrígelos antes de empaquetar.")

    meta = frontmatter(skill)
    name = meta["name"]
    description = meta.get("description", "")
    os.makedirs(output_dir, exist_ok=True)
    target = os.path.join(output_dir, name + ".zip")
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        for rel in FILES:
            source = os.path.join(REPO, rel)
            if short and rel == "SKILL.md":
                with open(source, encoding="utf-8") as f:
                    text = f.read()
                text = re.sub(r"(?m)^description: .*$", lambda _: 'description: "%s"' % DESCRIPCION_CORTA, text, count=1)
                archive.writestr("%s/%s" % (name, rel), text.encode("utf-8"))
            else:
                archive.write(source, "%s/%s" % (name, rel))
    return target, name, DESCRIPCION_CORTA if short else description


def main(argv=None):
    # En Windows la consola o una tubería pueden no ser UTF-8: mejor "?" que UnicodeEncodeError.
    for stream in (sys.stdout, sys.stderr):
        if hasattr(stream, "reconfigure"):
            stream.reconfigure(errors="replace")
    parser = argparse.ArgumentParser(prog="empaquetar.py", description=__doc__.splitlines()[0])
    parser.add_argument("--salida", default=os.path.join(REPO, "dist"), help="carpeta destino (por defecto: dist/)")
    parser.add_argument("--corta", action="store_true",
                        help="usa en el ZIP una descripción de <= 200 caracteres (el repo no cambia)")
    args = parser.parse_args(argv)

    target, name, description = build(args.salida, short=args.corta)
    print("✓ %s (carpeta %s/ con %s)" % (target, name, ", ".join(FILES)))
    if len(description) > CLAUDE_AI_DESCRIPTION_LIMIT:
        print("⚠ description mide %d caracteres. La ayuda de claude.ai menciona un máximo de %d "
              "(la especificación de Agent Skills permite 1024). Si la subida la rechaza, vuelve a "
              "empaquetar con --corta."
              % (len(description), CLAUDE_AI_DESCRIPTION_LIMIT))
    print("Súbelo en claude.ai → Customize → Skills → Add → Upload skill, y actívalo en esa misma página.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
