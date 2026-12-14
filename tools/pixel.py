"""Small pixel-art helpers shared by the asset generators.

All game art in TENSE BREAKER is produced by these scripts so the style
stays consistent (same outline colour, same shading rules, same palettes).
"""
from PIL import Image, ImageDraw
import random

OUTLINE = (26, 20, 35, 255)


def hexc(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)


def shade(c, f):
    """f < 1 darkens, f > 1 lightens."""
    if f < 1:
        return tuple(max(0, int(v * f)) for v in c[:3]) + (c[3] if len(c) > 3 else 255,)
    return tuple(min(255, int(v + (255 - v) * (f - 1))) for v in c[:3]) + (c[3] if len(c) > 3 else 255,)


def from_ascii(rows, pal):
    """Turn a list of strings into an RGBA image. '.' is transparent."""
    h = len(rows)
    w = max(len(r) for r in rows)
    img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch == '.' or ch == ' ':
                continue
            if ch not in pal:
                raise KeyError(f"palette missing '{ch}' in row {y}: {row}")
            px[x, y] = pal[ch]
    return img


def override(rows, changes):
    out = list(rows)
    for i, r in changes.items():
        out[i] = r
    return out


def add_outline(img, color=OUTLINE, diagonal=False):
    """Draw an outline around every opaque pixel."""
    w, h = img.size
    src = img.load()
    out = img.copy()
    dst = out.load()
    offs = [(1, 0), (-1, 0), (0, 1), (0, -1)]
    if diagonal:
        offs += [(1, 1), (-1, 1), (1, -1), (-1, -1)]
    for y in range(h):
        for x in range(w):
            if src[x, y][3] != 0:
                continue
            for dx, dy in offs:
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] > 0 and src[nx, ny][:3] != color[:3]:
                    dst[x, y] = color
                    break
    return out


def sheet(frames, cols=None):
    """Pack equal-size frames into a horizontal (or grid) sheet."""
    fw, fh = frames[0].size
    cols = cols or len(frames)
    rows = (len(frames) + cols - 1) // cols
    s = Image.new('RGBA', (fw * cols, fh * rows), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        s.paste(f, ((i % cols) * fw, (i // cols) * fh), f)
    return s


def shift(img, dx, dy):
    out = Image.new('RGBA', img.size, (0, 0, 0, 0))
    out.paste(img, (dx, dy), img)
    return out


class Painter:
    """Shape-based painter with automatic lighting and outline.

    Shapes are filled with a base colour; `light()` then shades pixels
    depending on their distance to the shape edge in the light direction,
    giving the classic top-left lit pixel-art look.
    """

    def __init__(self, w, h):
        self.img = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.img)
        self.w, self.h = w, h

    def ellipse(self, box, col):
        self.d.ellipse(box, fill=col)

    def rect(self, box, col):
        self.d.rectangle(box, fill=col)

    def poly(self, pts, col):
        self.d.polygon(pts, fill=col)

    def line(self, pts, col, width=1):
        self.d.line(pts, fill=col, width=width)

    def px(self, x, y, col):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.img.putpixel((x, y), col)

    def shade_region(self, base, light, dark):
        """Replace pixels of colour `base`: top/left edges -> light, bottom/right -> dark."""
        p = self.img.load()
        w, h = self.img.size
        orig = self.img.copy().load()
        for y in range(h):
            for x in range(w):
                if orig[x, y] != base:
                    continue
                up = orig[x, y - 1] if y > 0 else (0, 0, 0, 0)
                lf = orig[x - 1, y] if x > 0 else (0, 0, 0, 0)
                dn = orig[x, y + 1] if y < h - 1 else (0, 0, 0, 0)
                rt = orig[x + 1, y] if x < w - 1 else (0, 0, 0, 0)
                dn2 = orig[x, y + 2] if y < h - 2 else (0, 0, 0, 0)
                if dn != base or rt != base or dn2 != base:
                    p[x, y] = dark
                elif up != base or lf != base:
                    p[x, y] = light

    def outline(self, color=OUTLINE):
        self.img = add_outline(self.img, color)
        self.d = ImageDraw.Draw(self.img)
        return self.img


def noise_rng(seed):
    return random.Random(seed)
