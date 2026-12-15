# Icône retenue de mSOUND : fond ambre commun aux outils mTRIM, mSOUND, mSLICE et mSNAP, onde encre (contraste 8,4:1). Sortie : PNG 1024 (suréchantillonné).
import sys
from PIL import Image, ImageDraw
K = 4; S = 1024 * K
im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rounded_rectangle([100 * K, 100 * K, 924 * K - 1, 924 * K - 1], radius=185 * K, fill="#E8A257")
H = [120, 230, 360, 260, 440, 300, 200, 330, 150]; w, gap = 44, 30
x = (1024 - (len(H) * w + (len(H) - 1) * gap)) / 2
for h in H:
    d.rounded_rectangle([x * K, (512 - h / 2) * K, (x + w) * K - 1, (512 + h / 2) * K - 1], radius=w / 2 * K, fill="#1C1408"); x += w + gap
im.resize((1024, 1024), Image.LANCZOS).save(sys.argv[1] if len(sys.argv) > 1 else "mSOUND_1024.png")
