#!/usr/bin/env python3
"""Couleur dominante d'un fond d'écran, pondérée par la surface qu'elle occupe.

matugen choisit la couleur la plus saturée (sur le fond Outer Wilds : l'orange d'un petit feu de camp).
Ici on regroupe les pixels colorés par teinte, chaque pixel compte selon sa saturation et sa luminosité,
et on garde la famille de teintes qui couvre le plus de l'image. Les pixels presque noirs, blancs ou gris
(ciel étoilé, brume) ne votent pas. Sortie : une couleur #rrggbb, passée à `matugen color hex`.
"""
import colorsys
import sys
import warnings

from PIL import Image

# une image géante coûte trop de mémoire et de temps : refusée (le repli est une teinte neutre)
Image.MAX_IMAGE_PIXELS = 100_000_000
warnings.simplefilter("error", Image.DecompressionBombWarning)

CASES = 36  # familles de teintes de 10°


def dominante(chemin):
    try:
        image = Image.open(chemin)
        image.draft("RGB", (240, 240))
        image.thumbnail((240, 240))
        image = image.convert("RGB")
    except Exception:
        return "#7f8fa6"
    poids = [0.0] * CASES
    sommes = [[0.0, 0.0, 0.0] for _ in range(CASES)]
    pixels = image.get_flattened_data() if hasattr(image, "get_flattened_data") else image.getdata()
    for r, g, b in pixels:
        h, s, v = colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)
        if v < 0.12 or s < 0.18:
            continue
        p = s * v
        case = int(h * CASES) % CASES
        poids[case] += p
        sommes[case][0] += r * p
        sommes[case][1] += g * p
        sommes[case][2] += b * p
    if not any(poids):
        return "#7f8fa6"  # image sans couleur : gris bleuté neutre
    # une famille et ses deux voisines, pour ne pas couper une teinte à cheval sur deux cases
    lisse = [poids[i - 1] + poids[i] + poids[(i + 1) % CASES] for i in range(CASES)]
    meilleure = max(range(CASES), key=lambda i: lisse[i])
    total = [0.0, 0.0, 0.0]
    p_total = 0.0
    for i in (meilleure - 1, meilleure, (meilleure + 1) % CASES):
        p_total += poids[i]
        for k in range(3):
            total[k] += sommes[i][k]
    return "#{:02x}{:02x}{:02x}".format(*(round(c / p_total) for c in total))


if __name__ == "__main__":
    print(dominante(sys.argv[1]))
