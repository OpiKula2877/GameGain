"""Převede PNG z textury.py na úsporné WebP. Potřebuje Pillow."""
import pathlib

from PIL import Image

for path in sorted((pathlib.Path(__file__).parent.parent / "assets" / "textury").glob("*.png")):
    quality = 95 if path.stem.endswith("_normal") else 90
    Image.open(path).save(path.with_suffix(".webp"), quality=quality, method=4)
    path.unlink()
