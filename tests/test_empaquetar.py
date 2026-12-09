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


if __name__ == "__main__":
    unittest.main()
