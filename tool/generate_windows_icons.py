"""Regenerate Windows icons from the supplied artwork (requires Pillow)."""

from pathlib import Path

from PIL import Image


resources = (
    Path(__file__).resolve().parents[1]
    / "apps/desktop/windows/runner/resources"
)
with Image.open(resources / "app_icon.png") as source:
    source = source.convert("RGBA")
    if source.width != source.height:
        raise ValueError("The icon artwork must be square.")
    for name, sizes in (
        ("app_icon.ico", (16, 20, 24, 32, 40, 48, 64, 128, 256)),
        ("tray_icon.ico", (16, 20, 24, 32, 40, 48, 64)),
    ):
        source.save(
            resources / name,
            format="ICO",
            sizes=[(size, size) for size in sizes],
            bitmap_format="bmp",
        )
        print(f"Generated {name}: {', '.join(map(str, sizes))} px")
