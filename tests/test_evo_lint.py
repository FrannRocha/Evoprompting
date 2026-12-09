"""Pruebas del validador tools/evo_lint.py (solo biblioteca estándar).

evo-lint: ignore-file — este archivo tiene comentarios EVO rotos a propósito.
"""

import datetime
import io
import os
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import evo_lint  # noqa: E402

TODAY = datetime.date(2026, 12, 9)
OK = "<!-- EVO · FILTRO: descarta scams. POR QUÉ: evita reportes. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. -->"


def lint(text, name="prompt.md", sections=False):
    with tempfile.TemporaryDirectory() as tmp:
        path = os.path.join(tmp, name)
        with open(path, "w", encoding="utf-8") as f:
            f.write(text)
        findings, count = evo_lint.lint_file(path, sections=sections, today=TODAY)
    return [(f.level, f.message) for f in findings], count


def messages(text, **kwargs):
    return " | ".join(m for _, m in lint(text, **kwargs)[0])


class Comentarios(unittest.TestCase):
    def test_comentario_valido(self):
        self.assertEqual(lint(OK), ([], 1))

    def test_separadores_con_punto(self):
        text = "# EVO · IDIOMA: español. POR QUÉ: nativo. FUENTE: propio. EFECTIVIDAD: sin medir. CAMBIOS: ninguno."
        self.assertEqual(lint(text, name="a.yaml"), ([], 1))

    def test_etiqueta_en_minusculas(self):
        self.assertIn("MAYÚSCULAS", messages(OK.replace("FILTRO", "filtro")))

    def test_etiqueta_con_acento_y_guion(self):
        self.assertEqual(lint(OK.replace("FILTRO", "QUÉ-ES"))[0], [])
        self.assertEqual(lint(OK.replace("FILTRO", "ÍNDICE PRINCIPAL"))[0], [])

    def test_campo_faltante(self):
        self.assertIn("falta el campo FUENTE", messages(OK.replace("FUENTE: propio. ", "")))

    def test_campos_fuera_de_orden(self):
        text = OK.replace("POR QUÉ: evita reportes. FUENTE: propio.", "FUENTE: propio. POR QUÉ: evita reportes.")
        self.assertIn("fuera de orden", messages(text))

    def test_que_hace_vacio(self):
        self.assertIn("qué hace", messages(OK.replace("descarta scams. ", "")))

    def test_efectividad_vacia(self):
        self.assertIn("EFECTIVIDAD vacía", messages(OK.replace("sin medir", "")))

    def test_cambios_sin_fecha(self):
        self.assertIn("sin fecha", messages(OK.replace("ninguno", "ajusté el regex")))

    def test_cambios_con_fecha(self):
        self.assertEqual(lint(OK.replace("ninguno", "2026-06-27 → creado. 2026-07-02(2) → ajuste"))[0], [])

    def test_fecha_imposible(self):
        self.assertIn("fecha imposible", messages(OK.replace("ninguno", "2026-02-30 → x")))

    def test_fecha_futura_es_aviso(self):
        findings, _ = lint(OK.replace("ninguno", "2099-01-01 → x"))
        self.assertEqual(findings[0][0], "aviso")

    def test_fechas_fuera_de_orden(self):
        self.assertIn("fuera de orden", messages(OK.replace("ninguno", "2026-07-02 → a. 2026-06-01 → b")))

    def test_ninguno_con_fechas(self):
        self.assertIn("se reemplaza", messages(OK.replace("ninguno", "ninguno → 2026-07-02 → x")))

    def test_tag_vibe_es_aviso(self):
        findings, _ = lint(OK.replace("EVO", "VIBE"))
        self.assertEqual(findings, [("aviso", findings[0][1])])
        self.assertIn("VIBE", findings[0][1])

    def test_comentario_en_varias_lineas_html(self):
        text = ("<!-- EVO · MULTI: abarca\nvarias líneas. POR QUÉ: z. FUENTE: y.\n"
                "EFECTIVIDAD: sin medir. CAMBIOS: 2026-01-01 → creado. -->\n")
        self.assertEqual(lint(text), ([], 1))

    def test_comentario_en_varias_lineas_python(self):
        text = ("def f():\n    # EVO · VALIDACIÓN: email. POR QUÉ: prevenir\n"
                "    # inyecciones. FUENTE: propio. EFECTIVIDAD: sin medir.\n    # CAMBIOS: ninguno.\n    return 1\n")
        self.assertEqual(lint(text, name="a.py"), ([], 1))

    def test_comentario_jsx(self):
        text = "{/* EVO · FAVORITA: ícono. POR QUÉ: estado. FUENTE: Nielsen. EFECTIVIDAD: sin medir. CAMBIOS: ninguno. */}"
        self.assertEqual(lint(text, name="a.jsx"), ([], 1))

    def test_comentario_sql(self):
        text = "-- EVO · ÍNDICE: acelera. POR QUÉ: O(n). FUENTE: logs. EFECTIVIDAD: sin medir. CAMBIOS: ninguno.\n"
        self.assertEqual(lint(text, name="a.sql"), ([], 1))

    def test_archivo_companero(self):
        text = "### SEMVER — version\n\nEVO · SEMVER: versión. POR QUÉ: x. FUENTE: npm. EFECTIVIDAD: sin medir. CAMBIOS: ninguno.\n"
        self.assertEqual(lint(text, name="package.json.evo.md"), ([], 1))

    def test_mencion_en_prosa_no_cuenta(self):
        self.assertEqual(lint("Se anota `EVO · PERSONALIDAD: fija el rol…`."), ([], 0))
        self.assertEqual(lint("Los comentarios `VIBE · ...` siguen valiendo."), ([], 0))

    def test_plantilla_no_cuenta(self):
        self.assertEqual(lint("EVO · <ETIQUETA>: <qué hace> · POR QUÉ: <razón>"), ([], 0))
        self.assertEqual(lint("> EVO · ETIQUETA: qué hace · CAMBIOS: AAAA-MM-DD → qué cambió"), ([], 0))

    def test_pragma_ignore(self):
        self.assertEqual(lint("<!-- EVO · ROTO: nada evo-lint: ignore -->"), ([], 0))

    def test_pragma_ignore_file(self):
        self.assertEqual(lint("<!-- evo-lint: ignore-file -->\n<!-- EVO · ROTO: nada -->"), ([], 0))


class Secciones(unittest.TestCase):
    def test_seccion_sin_evo(self):
        text = "## Uno\n" + OK + "\n## Dos\nsin comentario\n"
        self.assertIn("## Dos", messages(text, sections=True))

    def test_subseccion_cubre_a_la_seccion(self):
        text = "## Uno\nintro\n### 1.1\n" + OK + "\n"
        self.assertEqual(lint(text, sections=True)[0], [])

    def test_titulos_dentro_de_bloque_de_codigo_no_cuentan(self):
        text = "## Uno\n" + OK + "\n```markdown\n## No es sección\n```\n"
        self.assertEqual(lint(text, sections=True)[0], [])


class Frontmatter(unittest.TestCase):
    def skill(self, frontmatter):
        return lint("---\n" + frontmatter + "\n---\n\n# Skill\n", name="SKILL.md")[0]

    def test_valido(self):
        self.assertEqual(self.skill('name: evoprompting\ndescription: "Hace algo: bien."'), [])

    def test_dos_puntos_sin_comillas(self):
        self.assertTrue(self.skill("name: evoprompting\ndescription: Hace algo: bien."))

    def test_descripcion_larga(self):
        found = self.skill('name: x\ndescription: "%s"' % ("a" * 1025))
        self.assertIn("1025", found[0][1])

    def test_nombre_invalido(self):
        self.assertIn("minúsculas", self.skill('name: Evo_Prompting\ndescription: "x"')[0][1])

    def test_sin_frontmatter(self):
        self.assertIn("sin frontmatter", lint("# Skill\n", name="SKILL.md")[0][0][1])

    def test_sin_pyyaml(self):
        saved = sys.modules.get("yaml")
        sys.modules["yaml"] = None  # fuerza ImportError
        try:
            self.assertTrue(self.skill("name: evoprompting\ndescription: Hace algo: bien."))
            self.assertEqual(self.skill('name: evoprompting\ndescription: "Hace algo: bien."'), [])
        finally:
            if saved is None:
                del sys.modules["yaml"]
            else:
                sys.modules["yaml"] = saved


class Cli(unittest.TestCase):
    def run_cli(self, *args):
        out, err = io.StringIO(), io.StringIO()
        with redirect_stdout(out), redirect_stderr(err):
            try:
                code = evo_lint.main(list(args))
            except SystemExit as exc:
                code = exc.code
        return code, out.getvalue(), err.getvalue()

    def test_codigos_de_salida(self):
        with tempfile.TemporaryDirectory() as tmp:
            good = os.path.join(tmp, "ok.md")
            bad = os.path.join(tmp, "mal.md")
            warn = os.path.join(tmp, "aviso.md")
            for path, text in ((good, OK), (bad, OK.replace("FUENTE: propio. ", "")),
                               (warn, OK.replace("EVO", "VIBE"))):
                with open(path, "w", encoding="utf-8") as f:
                    f.write(text)
            self.assertEqual(self.run_cli(good)[0], 0)
            self.assertEqual(self.run_cli(bad)[0], 1)
            self.assertEqual(self.run_cli(warn)[0], 0)
            self.assertEqual(self.run_cli("--estricto", warn)[0], 1)
            code, out, _ = self.run_cli(tmp)
            self.assertEqual(code, 1)
            self.assertIn("mal.md:1: error", out)
            self.assertEqual(self.run_cli(os.path.join(tmp, "no-existe"))[0], 2)

    def test_el_repo_pasa_su_propio_validador(self):
        repo = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
        self.assertEqual(self.run_cli("--estricto", "-q", repo)[0], 0)
        self.assertEqual(self.run_cli("--secciones", "-q", os.path.join(repo, "SKILL.md"))[0], 0)


if __name__ == "__main__":
    unittest.main()
