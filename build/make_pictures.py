"""Draws two pictures of the slides: the 29 teams, and one confidence interval. python build/make_pictures.py"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

OUT = Path(__file__).resolve().parents[1] / "slides"
RED, BLUE, PALE, INK = "#98182a", "#1c4a85", "#a9c0e4", "#1b1b1b"


def font(size, bold=False):
    for f in (("arialbd.ttf", "Arial Bold.ttf", "LiberationSans-Bold.ttf") if bold else ("arial.ttf", "Arial.ttf", "LiberationSans-Regular.ttf")):
        try:
            return ImageFont.truetype(f, size)
        except OSError:
            pass
    return ImageFont.load_default(size)


def teams():
    im = Image.new("RGB", (1500, 760), "white")
    d = ImageDraw.Draw(im)
    for i in range(29):
        x, y = 130 + (i // 5) * 240, 90 + (i % 5) * 145
        if i < 20:
            d.ellipse([x - 55, y - 55, x + 55, y + 55], fill=RED)
        else:
            d.ellipse([x - 52, y - 52, x + 52, y + 52], outline=BLUE, width=12)
    im.save(OUT / "teams.png", optimize=True)


def interval(gap=-4.12, low=-9.81, high=1.92):
    """The model with discipline, years since the PhD and rank; tests/test_kit.py checks these three numbers."""
    im = Image.new("RGB", (2300, 520), "white")
    d = ImageDraw.Draw(im)
    at = lambda v: 150 + (v + 15) * 100  # noqa: E731
    d.line([at(-15), 330, at(5), 330], fill=INK, width=5)
    for v in range(-15, 6, 5):
        d.line([at(v), 330, at(v), 355], fill=INK, width=5)
        d.text((at(v), 375), f"{v}%".replace("-", "−"), font=font(58), fill=INK, anchor="ma")
    for y in range(40, 330, 28):
        d.line([at(0), y, at(0), y + 14], fill=INK, width=5)
    d.text((at(0) + 20, 40), "no gap", font=font(58), fill=INK, anchor="la")
    d.line([at(low), 200, at(high), 200], fill=BLUE, width=20)
    for v in (low, high):
        d.line([at(v), 160, at(v), 240], fill=BLUE, width=20)
    d.ellipse([at(gap) - 36, 164, at(gap) + 36, 236], fill=RED)
    im.save(OUT / "interval.png", optimize=True)


if __name__ == "__main__":
    teams()
    interval()
