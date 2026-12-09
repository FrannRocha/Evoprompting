# Contribuciones

¡Gracias por querer mejorar Evoprompting!

## Cómo reportar bugs

Si encontraste un problema:
1. Verifica que no esté reportado en **Issues**.
2. Crea un nuevo issue con la plantilla **Reportar un bug**, que pide:
   - Descripción clara del problema.
   - Pasos para reproducir.
   - Comportamiento esperado vs. actual.
   - Tu contexto (qué tipo de archivo, qué lenguaje, qué modelo de IA, etc.).

## Cómo proponer mejoras

¿Tienes una idea para mejorar Evoprompting?
1. Abre un issue con la plantilla **Proponer una mejora** (lleva la etiqueta `enhancement`) describiendo:
   - El problema que resuelve.
   - Cómo afecta a los usuarios.
   - Ejemplos de uso.
2. Discute con el autor antes de trabajar (para no duplicar esfuerzo).

## Cómo enviar un PR

1. Haz un **fork** del repo.
2. Crea una rama: `git checkout -b feature/tu-idea`.
3. Haz tus cambios respetando **Evoprompting** (este proyecto se aplica la metodología a sí mismo: cada bloque de `SKILL.md` lleva su comentario EVO).
4. Actualiza `README.md` y `SKILL.md` si hay cambios en el formato.
5. Corre las pruebas y el validador (no necesitan nada más que bash y Python 3):
   ```bash
   bash tests/run.sh
   python3 tools/evo_lint.py --estricto .
   python3 tools/evo_lint.py --secciones SKILL.md
   ```
6. Envía un PR describiendo qué cambia y por qué.

## Estándar de código

- Mantén el formato limpio.
- Los comentarios EVO llevan **5 campos** (ver `SKILL.md` §3).
- Nunca borres el historial de `CAMBIOS`.
- Si editas una sección, anota tu cambio en `CAMBIOS` con fecha.
- Si encuentras un tag `VIBE ·` (v1 del formato), migra a `EVO ·` al editar ese bloque, conservando el historial (ver `SKILL.md` §13).

## Preguntas

Abre un issue con la plantilla **Hacer una pregunta** (etiqueta `question`) o contáctame en [LinkedIn](https://www.linkedin.com/in/francisco-cruz-4982063a4).

---

Gracias por contribuir a que Evoprompting sea mejor. 🙌
