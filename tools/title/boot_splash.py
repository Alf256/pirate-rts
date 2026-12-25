"""Image affichée pendant le chargement du jeu : l'emblème et le titre.

Usage, depuis la racine : pip install pillow fonttools brotli, puis python3 tools/title/boot_splash.py
"""

import io
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import Image, ImageDraw, ImageFilter, ImageFont

ASSETS = Path(__file__).resolve().parents[2] / "assets"
SIZE = (1920, 1080)
# Même couleur que `application/boot_splash/bg_color` et que le voile de home_screen.tscn.
BACKGROUND = (8, 28, 38)
GOLD = (240, 204, 128)
TITLE = "Les Frères de la Côte"


def load_font(size: int) -> ImageFont.FreeTypeFont:
    # Pillow ne lit pas le format woff2.
    font = TTFont(ASSETS / "fonts" / "im_fell_english_sc.woff2")
    font.flavor = None
    plain = io.BytesIO()
    font.save(plain)
    plain.seek(0)
    return ImageFont.truetype(plain, size)


def main() -> None:
    # Une lueur au milieu, éteinte avant les bords pour se fondre dans la couleur unie.
    glow = Image.new("L", SIZE, 0)
    ImageDraw.Draw(glow).ellipse((620, 160, 1300, 840), fill=130)
    glow = glow.filter(ImageFilter.GaussianBlur(120))
    image = Image.new("RGB", SIZE, BACKGROUND)
    image.paste((22, 78, 94), mask=glow)
    emblem = Image.open(ASSETS / "icon.png").convert("RGBA").resize((480, 480), Image.Resampling.LANCZOS)
    image.paste(emblem, ((SIZE[0] - 480) // 2, 230), emblem)
    ImageDraw.Draw(image).text((SIZE[0] // 2, 810), TITLE, font=load_font(104), fill=GOLD, anchor="mm")
    image.save(ASSETS / "boot_splash.png")


main()
