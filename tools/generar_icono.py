#!/usr/bin/env python3
"""El icono del ejecutable de Windows (icon.ico) a partir de icon.png.

    python3 tools/generar_icono.py

icon.png es pixel art de 128x128. Hacia arriba (256) se amplía sin suavizar, para que siga
siendo pixel art; hacia abajo (64, 48, 32, 24, 16) se reduce con un filtro de caja, que a esos
tamaños se lee mejor que quedarse con un píxel de cada tantos. El preset "Windows" de
export_presets.cfg lo usa (application/icon, con application/modify_resources activado).
"""

import os
import sys

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ORIGEN = os.path.join(RAIZ, "icon.png")
DESTINO = os.path.join(RAIZ, "icon.ico")
TAMANOS = [256, 128, 64, 48, 32, 24, 16]


def main() -> int:
    base = Image.open(ORIGEN).convert("RGBA")
    lado = base.size[0]
    imagenes = []
    for t in TAMANOS:
        filtro = Image.Resampling.NEAREST if t >= lado else Image.Resampling.BOX
        imagenes.append(base.resize((t, t), filtro))
    # Pillow guarda en el .ico los tamaños de "sizes" sacándolos de la primera imagen; con
    # append_images usa cada una tal cual (la de 256 se guarda en PNG dentro del .ico).
    imagenes[0].save(DESTINO, format="ICO", sizes=[(t, t) for t in TAMANOS], append_images=imagenes[1:])
    print("escrito", os.path.relpath(DESTINO, RAIZ), "con", ", ".join(str(t) for t in TAMANOS))
    return 0


if __name__ == "__main__":
    sys.exit(main())
