"""Compose title treatments over moving shots without changing the Studio canvas."""
from pathlib import Path
from cuts import ESSAYS
from functools import lru_cache
from PIL import Image, ImageDraw, ImageFont, ImageOps

W, H = 1080, 1920
INK = "#fff9ef"
FONTS = Path("/System/Library/Fonts")
PALETTE = {"diary": "#ffd39a", **dict.fromkeys(ESSAYS, "#deff60")}


@lru_cache(None)
def font(face, size):
    file, index = {
        "label": ("Avenir Next", 0),
        "roman": ("Supplemental/Baskerville", 4),
        "italic": ("Supplemental/Baskerville", 5),
        "grotesk": ("HelveticaNeue", 1),
        "poster": ("HelveticaNeue", 9),
    }[face]
    return ImageFont.truetype(str(FONTS / (file + ".ttc")), size, index=index)


def spaced(draw, x, y, words, size, colour, spacing=4):
    face = font("label", size)
    for char in words:
        draw.text((x, y), char, fill=colour, font=face, anchor="ls")
        x += face.getlength(char) + spacing


def matte(cut, end=False):
    # Leave the eyes uncovered. Keep contrast on white paper and on the train platform.
    mask = Image.new("L", (1, H))
    for y in range(H):
        top = max(0, 1 - y / 470) ** 1.3
        base = min(1, max(0, (y - 650) / 720))
        opacity = max(.65 * top, .83 * base * base * (3 - 2 * base), .07)
        mask.putpixel((0, y), int(255 * max(opacity, .60 if end else 0)))
    layer = Image.new("RGBA", (W, H), "#140e11" if cut == "diary" else "#090a0b")
    layer.putalpha(mask.resize(layer.size))
    draw = ImageDraw.Draw(layer)
    key = PALETTE[cut]
    draw.rectangle((84, 141, 98, 155), fill=key)
    spaced(draw, 117, 160, "RATIONALGRID", 25, INK, 3)
    if not end:
        spaced(draw, 85, 210, ESSAYS.get(cut, ESSAYS["proof"])["work"], 22, INK, 3)
    else:
        spaced(draw, 85, 1550, "AI NARRATION", 23, INK, 3)
    return layer


def caption(cut, text, end=False, poster=False):
    layer = Image.new("RGBA", (W, H))
    draw = ImageDraw.Draw(layer)
    lines = text.split("/")
    serif = cut == "diary"
    faces = ["roman" if serif else "grotesk"] * len(lines)
    if serif:
        faces[-1] = "italic"
    if poster and not serif:
        faces = ["poster"] * len(lines)
    size = 144 if poster else 121 if serif else 108
    width = 860
    while max(font(face, size).getlength(line) for line, face in zip(lines, faces)) > width:
        size -= 1
    gap = int(size * 1.06)
    bottom = 1190 if end else 1408 if poster else 1365
    y = bottom - gap * (len(lines) - 1)
    if poster and not serif:
        spaced(draw, 87, y - size - 6, ESSAYS[cut]["author"], 30, PALETTE[cut])
    for i, (line, face) in enumerate(zip(lines, faces)):
        colour = PALETTE[cut] if i == len(lines) - 1 else INK
        draw.text((85, y), line, font=font(face, size), anchor="ls", fill=colour,
                  stroke_width=1 if serif else 0)
        y += gap
    if end:
        draw.line((88, 1250, 182, 1250), fill=PALETTE[cut], width=5)
        draw.text((84, 1350), "rationalgrid.ai", font=font("grotesk", 58), fill=INK, anchor="ls")
    return layer


def make_poster(cut, source, out):
    image = ImageOps.fit(Image.open(source).convert("RGB"), (W, H), centering=(.54, .35))
    if cut == "waiter":
        # The face occupies the top third of the full-length shot.
        image = image.crop((324, 126, 1017, 1358)).resize((W,H), Image.Resampling.LANCZOS)
    if cut in ESSAYS:
        image = ImageOps.grayscale(image).convert("RGB")
    words = "Who wrote/tomorrow?" if cut == "diary" else ESSAYS[cut]["headline"]
    image = Image.alpha_composite(image.convert("RGBA"), matte(cut))
    image = Image.alpha_composite(image, caption(cut, words, poster=True))
    image.convert("RGB").save(out, quality=91)
