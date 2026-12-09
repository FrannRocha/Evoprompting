"""Pruebas de tools/empaquetar.py: el ZIP que se sube a claude.ai."""

import io
import os
import sys
import tempfile
import unittest
import zipfile
from contextlib import redirect_stdout

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "tools"))
import empaquetar  # noqa: E402


class Empaquetar(unittest.TestCase):
    def test_zip_con_la_carpeta_de_la_skill_en_la_raiz(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = io.StringIO()
            with redirect_stdout(out):
                self.assertEqual(empaquetar.main(["--salida", tmp]), 0)
            path = os.path.join(tmp, "evoprompting.zip")
            with zipfile.ZipFile(path) as archive:
                names = sorted(archive.namelist())
                skill = archive.read("evoprompting/SKILL.md").decode("utf-8")
            self.assertEqual(names, ["evoprompting/LICENSE", "evoprompting/SKILL.md",
                                     "evoprompting/tools/evo_lint.py"])
            self.assertTrue(skill.startswith("---\nname: evoprompting\n"))
            self.assertIn("Upload skill", out.getvalue())

    def test_avisa_si_la_descripcion_pasa_de_200(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = io.StringIO()
            with redirect_stdout(out):
                empaquetar.main(["--salida", tmp])
            _, _, description = empaquetar.build(tmp)
            if len(description) > 200:
                self.assertIn("⚠ description mide", out.getvalue())
            else:
                self.assertNotIn("⚠", out.getvalue())

    def test_corta_cambia_solo_la_descripcion_del_zip(self):
        self.assertLessEqual(len(empaquetar.DESCRIPCION_CORTA), 200)
        with open(os.path.join(empaquetar.REPO, "SKILL.md"), encoding="utf-8") as f:
            repo_skill = f.read()
        with tempfile.TemporaryDirectory() as tmp:
            out = io.StringIO()
            with redirect_stdout(out):
                self.assertEqual(empaquetar.main(["--salida", tmp, "--corta"]), 0)
            with zipfile.ZipFile(os.path.join(tmp, "evoprompting.zip")) as archive:
                zipped = archive.read("evoprompting/SKILL.md").decode("utf-8")
            self.assertNotIn("⚠", out.getvalue())
        self.assertIn('description: "%s"' % empaquetar.DESCRIPCION_CORTA, zipped)
        # Fuera de la descripción, el SKILL.md del ZIP es idéntico al del repo.
        strip = lambda s: [l for l in s.splitlines() if not l.startswith("description:")]
        self.assertEqual(strip(zipped), strip(repo_skill))
        with open(os.path.join(empaquetar.REPO, "SKILL.md"), encoding="utf-8") as f:
            self.assertEqual(f.read(), repo_skill)
        with tempfile.TemporaryDirectory() as tmp:
            path = os.path.join(tmp, "SKILL.md")
            with open(path, "w", encoding="utf-8") as f:
                f.write(zipped)
            self.assertEqual(evo_lint_findings(path), [])


def evo_lint_findings(path):
    import evo_lint
    return [str(f) for f in evo_lint.lint_file(path)[0]]


if __name__ == "__main__":
    unittest.main()
