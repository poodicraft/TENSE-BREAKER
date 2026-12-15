"""Generates tiles, props and parallax backgrounds for the four worlds."""
import os
import math
import random
from PIL import Image, ImageDraw, ImageFilter
from pixel import hexc, mix, shade, OUTLINE, from_ascii, sheet

ROOT = os.path.join(os.path.dirname(__file__), '..')
TILES = os.path.join(ROOT, 'assets', 'tiles')
BG = os.path.join(ROOT, 'assets', 'backgrounds')
PROPS = os.path.join(ROOT, 'assets', 'sprites', 'props')
for d in (TILES, BG, PROPS):
    os.makedirs(d, exist_ok=True)

T = 16


# ------------------------------------------------------------------ fills
def fill_w1(x, y, r):
    base = [hexc('b5763c'), hexc('a66a34'), hexc('9a5f2e')]
    c = base[(x * 7 + y * 13 + r.randint(0, 2)) % 3]
    return c


def fill_w2(x, y, r):
    c = hexc('2a2f4a')
    if x % 8 == 0 or y % 8 == 0:
        c = hexc('1f2338')
    if (x % 8 == 1 and y % 8 == 1) or (x % 8 == 6 and y % 8 == 6):
        c = hexc('4a5275')
    return c


def fill_w3(x, y, r):
    # stone bricks 8x8 offset each row
    row = y // 8
    ox = 4 if row % 2 else 0
    bx = (x + ox) % 8
    by = y % 8
    if by == 7 or bx == 7:
        return hexc('4b463f')
    if by == 0 or bx == 0:
        return hexc('a39b8e')
    return hexc('8c8478') if (x + y) % 5 else hexc('80786d')


def fill_w4(x, y, r):
    if x % 16 == 15 or y % 16 == 15:
        return hexc('6c7689')
    if x % 16 == 0 or y % 16 == 0:
        return hexc('e8eef5')
    c = hexc('c8d0dc')
    if (x in (3, 12)) and (y in (3, 12)):
        c = hexc('8a94a6')
    return c


FILLS = {1: fill_w1, 2: fill_w2, 3: fill_w3, 4: fill_w4}


def top_surface(w, img, rng):
    p = img.load()
    if w == 1:
        g1, g2, g3 = hexc('7be05a'), hexc('4fbf3f'), hexc('2f8a30')
        for x in range(T):
            h = 3 + (1 if rng.random() < 0.35 else 0)
            for y in range(h + 1):
                p[x, y] = g1 if y == 0 else (g2 if y < h else g3)
            if rng.random() < 0.18:
                p[x, h + 1] = g3
    elif w == 2:
        for x in range(T):
            p[x, 0] = hexc('b6fbff')
            p[x, 1] = hexc('2ef2ff')
            p[x, 2] = hexc('1aa6b8')
            p[x, 3] = hexc('15182a')
    elif w == 3:
        m1, m2 = hexc('8bb04a'), hexc('5c7f2e')
        for x in range(T):
            h = 2 + (1 if rng.random() < 0.4 else 0)
            for y in range(h):
                p[x, y] = m1 if y == 0 else m2
            if rng.random() < 0.15:
                p[x, h] = m2
                if rng.random() < 0.5:
                    p[x, h + 1] = m2
    elif w == 4:
        for x in range(T):
            p[x, 0] = hexc('ffffff')
            p[x, 1] = hexc('dfe7f2')
            p[x, 2] = hexc('4fa8ff') if (x // 4) % 2 == 0 else hexc('2a5f9e')
            p[x, 3] = hexc('8a94a6')


def make_tile(w, mask, seed):
    rng = random.Random(seed)
    img = Image.new('RGBA', (T, T))
    p = img.load()
    f = FILLS[w]
    for y in range(T):
        for x in range(T):
            p[x, y] = f(x, y, rng)
    # pebbles / details
    if w == 1:
        for _ in range(3):
            x, y = rng.randint(2, 13), rng.randint(5, 13)
            p[x, y] = hexc('d29a5c')
            p[x + 1, y] = hexc('7a4a26')
    if w == 3 and rng.random() < 0.5:
        x, y = rng.randint(2, 12), rng.randint(3, 12)
        p[x, y] = hexc('6b645a')
    up, right, down, left = mask & 1, mask & 2, mask & 4, mask & 8
    dark_edge = {1: hexc('6b3f24'), 2: hexc('0e1020'), 3: hexc('3a352f'), 4: hexc('5a6478')}[w]
    if not left:
        for y in range(T):
            p[0, y] = dark_edge
            p[1, y] = shade(p[1, y], 1.15)
    if not right:
        for y in range(T):
            p[T - 1, y] = dark_edge
            p[T - 2, y] = shade(p[T - 2, y], 0.8)
    if not down:
        for x in range(T):
            p[x, T - 1] = dark_edge
            p[x, T - 2] = shade(p[x, T - 2], 0.8)
    if not up:
        top_surface(w, img, rng)
        if not left:
            p[0, 0] = (0, 0, 0, 0)
        if not right:
            p[T - 1, 0] = (0, 0, 0, 0)
    return img


def oneway(w, part):
    img = Image.new('RGBA', (T, T))
    d = ImageDraw.Draw(img)
    if w == 1:
        top, mid, low = hexc('e0a96b'), hexc('c4864a'), hexc('8a5530')
    elif w == 2:
        top, mid, low = hexc('ffb8f4'), hexc('ff2bd6'), hexc('7a1470')
    elif w == 3:
        top, mid, low = hexc('b58a5a'), hexc('8f6a42'), hexc('5c4128')
    else:
        top, mid, low = hexc('b6fbff'), hexc('4fa8ff'), hexc('24508f')
    d.rectangle((0, 0, 15, 0), fill=top)
    d.rectangle((0, 1, 15, 3), fill=mid)
    d.rectangle((0, 4, 15, 4), fill=low)
    d.rectangle((0, 5, 15, 5), fill=OUTLINE)
    if w in (1, 3):
        for x in (4, 11):
            d.point((x, 2), fill=low)
    if part in ('left', 'single'):
        d.rectangle((0, 0, 0, 5), fill=OUTLINE)
        if w in (1, 3):
            d.rectangle((2, 6, 3, 9), fill=low)
    if part in ('right', 'single'):
        d.rectangle((15, 0, 15, 5), fill=OUTLINE)
        if w in (1, 3):
            d.rectangle((12, 6, 13, 9), fill=low)
    if w == 2:
        for x in range(0, 16, 4):
            d.point((x + 1, 2), fill=hexc('ffe6fb'))
    return img


def spikes(w):
    img = Image.new('RGBA', (T, T))
    d = ImageDraw.Draw(img)
    cols = {1: ('e6ecf2', 'a7b1bf', '6c7689'), 2: ('ffb8f4', 'ff2bd6', '8a1478'),
            3: ('c9a27a', '8f6a42', '5c4128'), 4: ('b6fbff', '2ef2ff', '1a7f9e')}[w]
    light, mid, dark = [hexc(c) for c in cols]
    for i in range(4):
        x0 = i * 4
        d.polygon([(x0, 15), (x0 + 2, 7), (x0 + 3, 15)], fill=mid)
        d.line([(x0 + 1, 13), (x0 + 2, 8)], fill=light)
        d.line([(x0 + 3, 15), (x0 + 3, 12)], fill=dark)
    d.rectangle((0, 14, 15, 15), fill=dark)
    return img


def crumble(w):
    img = make_tile(w, 15, 99)
    d = ImageDraw.Draw(img)
    crack = hexc('2a221c')
    d.line([(3, 0), (6, 5), (4, 9), (8, 15)], fill=crack)
    d.line([(6, 5), (12, 7), (15, 4)], fill=crack)
    d.rectangle((0, 0, 15, 15), outline=OUTLINE)
    return img


def bridge(w, ghost=False):
    img = Image.new('RGBA', (T, T))
    d = ImageDraw.Draw(img)
    c = {1: 'ffd23f', 2: '2ef2ff', 3: 'ffb347', 4: 'b46cff'}[w]
    col = hexc(c)
    if ghost:
        for x in range(0, 16, 2):
            d.point((x, 0), fill=col)
            d.point((x + 1, 15), fill=col)
        for y in range(0, 16, 2):
            d.point((0, y), fill=col)
            d.point((15, y + 1), fill=col)
        return img
    d.rectangle((0, 0, 15, 15), fill=shade(col, 0.55))
    d.rectangle((1, 1, 14, 14), fill=col)
    d.rectangle((2, 2, 13, 4), fill=shade(col, 1.45))
    d.rectangle((3, 7, 12, 12), fill=shade(col, 0.8))
    d.rectangle((0, 0, 15, 15), outline=OUTLINE)
    return img


def backwall(w, seed):
    rng = random.Random(seed)
    img = Image.new('RGBA', (T, T))
    p = img.load()
    for y in range(T):
        for x in range(T):
            c = FILLS[w](x, y, rng)
            p[x, y] = shade(c, 0.45)
    return img


def build_tiles():
    for w in (1, 2, 3, 4):
        atlas = Image.new('RGBA', (T * 16, T * 3))
        for mask in range(16):
            atlas.paste(make_tile(w, mask, mask * 31 + w), (mask * T, 0))
            atlas.paste(make_tile(w, mask, mask * 57 + w * 7 + 3), (mask * T, T))
        specials = [oneway(w, 'left'), oneway(w, 'mid'), oneway(w, 'right'), oneway(w, 'single'),
                    spikes(w), crumble(w), bridge(w), bridge(w, True), backwall(w, 1), backwall(w, 2)]
        for i, s in enumerate(specials):
            atlas.paste(s, (i * T, 2 * T))
        atlas.save(os.path.join(TILES, f'tiles_w{w}.png'))


# ------------------------------------------------------------------ props
def P(name, img):
    img.save(os.path.join(PROPS, name + '.png'))


def build_props():
    K = OUTLINE
    # ---- world 1
    P('w1_flower_red', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "......KKK.......",
        ".....KRRRK......", "....KRRYRRK.....", ".....KRRRK......", "......KGK.......",
        "....KKKGK.......", "....KGGGK.......", ".....KKGK.......", "......KGK......."],
        {'K': K, 'R': hexc('ff4d6d'), 'Y': hexc('ffd23f'), 'G': hexc('3fae55')}))
    P('w1_flower_yellow', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "................",
        "........KKK.....", ".......KYYYK....", ".......KYOYK....", ".......KYYYK....",
        "........KGKKK...", "........KGGGK...", "........KGKK....", "........KGK....."],
        {'K': K, 'O': hexc('ff9a2e'), 'Y': hexc('ffe066'), 'G': hexc('3fae55')}))
    bush = Image.new('RGBA', (32, 16))
    d = ImageDraw.Draw(bush)
    for (cx, cy, r) in [(8, 11, 6), (16, 8, 8), (25, 11, 6)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=hexc('3fae55'))
    for (cx, cy, r) in [(7, 9, 3), (14, 5, 4), (23, 9, 3)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=hexc('6fd86a'))
    d.rectangle((0, 15, 31, 15), fill=(0, 0, 0, 0))
    bush = add_outline_img(bush)
    P('w1_bush', bush)
    lamp = Image.new('RGBA', (16, 48))
    d = ImageDraw.Draw(lamp)
    d.rectangle((7, 8, 8, 47), fill=hexc('3b3b4f'))
    d.rectangle((5, 44, 10, 47), fill=hexc('3b3b4f'))
    d.rectangle((3, 2, 12, 8), fill=hexc('3b3b4f'))
    d.rectangle((4, 3, 11, 7), fill=hexc('fff2a8'))
    d.rectangle((5, 0, 10, 1), fill=hexc('3b3b4f'))
    P('w1_lamp', add_outline_img(lamp))
    tree = Image.new('RGBA', (32, 48))
    d = ImageDraw.Draw(tree)
    d.rectangle((13, 26, 18, 47), fill=hexc('8a5530'))
    d.rectangle((14, 26, 15, 47), fill=hexc('a66a34'))
    for (cx, cy, r) in [(16, 12, 11), (9, 20, 8), (23, 20, 8), (16, 22, 9)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=hexc('3fae55'))
    for (cx, cy, r) in [(12, 9, 5), (20, 14, 3), (8, 18, 3)]:
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=hexc('6fd86a'))
    for (x, y) in [(18, 8), (10, 22), (24, 18), (15, 16)]:
        d.ellipse((x, y, x + 2, y + 2), fill=hexc('ff4d6d'))
    P('w1_tree', add_outline_img(tree))
    P('w1_mailbox', from_ascii([
        "................", "................", "................", "....KKKKKKK.....",
        "...KBBBBBBBKK...", "...KBWWWWBBKRK..", "...KBBBBBBBKRK..", "...KBBBBBBBKK...",
        "...KKKKKKKKK....", ".......KGK......", ".......KGK......", ".......KGK......",
        ".......KGK......", ".......KGK......", "......KKGKK.....", "......KGGGK....."],
        {'K': K, 'B': hexc('3f8cff'), 'W': hexc('ffffff'), 'R': hexc('ff4d6d'), 'G': hexc('6c7689')}))
    # fence: a tileable segment (two posts + rails running to the right edge)
    # and an end post that closes the run, so fences read as one long fence
    fence_pal = {'K': K, 'W': hexc('fdf6e3'), 'w': hexc('d9cfb8')}
    P('w1_fence', from_ascii([
        "................", "................", "................", "................",
        ".KK......KK.....", "KWWK....KWWK....", "KWwKKKKKKWwKKKKK", "KWWWWWWWWWWWWWWW",
        "KWwKKKKKKWwKKKKK", "KWwK....KWwK....", "KWwKKKKKKWwKKKKK", "KWWWWWWWWWWWWWWW",
        "KWwKKKKKKWwKKKKK", "KWwK....KWwK....", "KWwK....KWwK....", "KKKK....KKKK...."],
        fence_pal))
    P('w1_fence_end', from_ascii([
        "................", "................", "................", "................",
        ".KK.............", "KWWK............", "KWwK............", "KWWK............",
        "KWwK............", "KWwK............", "KWwK............", "KWWK............",
        "KWwK............", "KWwK............", "KWwK............", "KKKK............"],
        fence_pal))
    # ---- world 2
    P('w2_antenna', from_ascii([
        ".......KK.......", "......KPPK......", ".......KK.......", ".......KK.......",
        "......KMMK......", ".......KK.......", ".....KKMMKK.....", "......KMMK......",
        ".......KK.......", "......KMMK......", "....KKKMMKKK....", ".....KMMMMK.....",
        "......KMMK......", "......KMMK......", ".....KMMMMK.....", "....KKKKKKKK...."],
        {'K': K, 'M': hexc('5b6488'), 'P': hexc('ff2bd6')}))
    P('w2_crate', from_ascii([
        "................", "................", "................", "................",
        "KKKKKKKKKKKKKKKK", "KMMMMMMMMMMMMMmK", "KMCCCCCCCCCCCMmK", "KMKKKKKKKKKKKMmK",
        "KMMMMMMMMMMMMMmK", "KMKKKKKKKKKKKMmK", "KMCCCCCCCCCCCMmK", "KMMMMMMMMMMMMMmK",
        "KMMKKMMMMMMKKMmK", "KMMKKMMMMMMKKMmK", "KmmmmmmmmmmmmmmK", "KKKKKKKKKKKKKKKK"],
        {'K': K, 'M': hexc('3a4066'), 'm': hexc('262a45'), 'C': hexc('2ef2ff')}))
    P('w2_holoplant', from_ascii([
        "................", "................", "................", "......C..C......",
        ".....CcC.CcC....", "....CcC...CcC...", "...CcC.CC..CcC..", "......CccC......",
        "....C..Cc..C....", "...CcC.Cc.CcC...", ".....CcCcCc.....", ".......Cc.......",
        "....KKKKKKKK....", "....KMMMMMmK....", ".....KMMMmK.....", ".....KKKKKK....."],
        {'K': K, 'M': hexc('5b6488'), 'm': hexc('393f5c'), 'C': hexc('5effa0'), 'c': hexc('2bbf6e')}))
    sign = Image.new('RGBA', (32, 32))
    d = ImageDraw.Draw(sign)
    d.rectangle((14, 14, 17, 31), fill=hexc('393f5c'))
    d.rectangle((1, 1, 30, 15), fill=hexc('15182a'), outline=hexc('ff2bd6'))
    d.rectangle((2, 2, 29, 14), outline=hexc('ff9af0'))
    for i, x in enumerate(range(5, 27, 5)):
        d.rectangle((x, 5, x + 3, 11), outline=hexc('2ef2ff'))
    P('w2_neonsign', add_outline_img(sign))
    P('w2_vent', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "................",
        "..KKKKKKKKKKKK..", "..KMMMMMMMMMMK..", "..KMKKKKKKKKMK..", "..KMMMMMMMMMMK..",
        "..KMKKKKKKKKMK..", "..KMMMMMMMMMMK..", ".KKKKKKKKKKKKKK.", ".KmmmmmmmmmmmmK."],
        {'K': K, 'M': hexc('5b6488'), 'm': hexc('393f5c')}))
    # ---- world 3
    torch_a = [
        "......KK........", ".....KYRK.......", "....KYYRRK......", "....KYWYRK......",
        ".....KYYK.......", "....KKKKKK......", "....KBBBBK......", ".....KBBK.......",
        ".....KBBK.......", ".....KBBK.......", ".....KBBK.......", "......KK........",
        "................", "................", "................", "................"]
    torch_b = [
        ".....KK.........", "....KRYK........", "....KRYYK.......", "....KYWYYK......",
        ".....KYYK.......", "....KKKKKK......", "....KBBBBK......", ".....KBBK.......",
        ".....KBBK.......", ".....KBBK.......", ".....KBBK.......", "......KK........",
        "................", "................", "................", "................"]
    tp = {'K': K, 'Y': hexc('ffd23f'), 'R': hexc('ff6a3d'), 'W': hexc('fff7d6'), 'B': hexc('6b4a2e')}
    P('w3_torch', sheet([from_ascii(torch_a, tp), from_ascii(torch_b, tp)]))
    col = Image.new('RGBA', (16, 32))
    d = ImageDraw.Draw(col)
    d.rectangle((3, 8, 12, 29), fill=hexc('b3ab9d'))
    d.rectangle((3, 8, 4, 29), fill=hexc('d6cfc2'))
    d.rectangle((11, 8, 12, 29), fill=hexc('8c8478'))
    for x in (6, 9):
        d.line([(x, 10), (x, 28)], fill=hexc('8c8478'))
    d.polygon([(3, 8), (6, 4), (8, 7), (11, 3), (12, 8)], fill=hexc('b3ab9d'))
    d.rectangle((1, 28, 14, 31), fill=hexc('8c8478'))
    P('w3_column', add_outline_img(col))
    ban = Image.new('RGBA', (16, 32))
    d = ImageDraw.Draw(ban)
    d.rectangle((1, 0, 14, 1), fill=hexc('6b4a2e'))
    d.polygon([(3, 2), (12, 2), (12, 26), (7, 22), (3, 26)], fill=hexc('a8282c'))
    d.rectangle((4, 2, 5, 23), fill=hexc('d8433f'))
    d.polygon([(7, 8), (9, 11), (7, 14), (5, 11)], fill=hexc('ffd23f'))
    P('w3_banner', add_outline_img(ban))
    P('w3_skulls', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "................",
        "................", ".....KKKK.......", "....KWWWWK......", "....KWKWKWK.....",
        "..KKKWWWWWKKKK..", ".KWWWKKWKKWWWWK.", ".KWKWKWWWKWKWKK.", "KKKKKKKKKKKKKKKK"],
        {'K': K, 'W': hexc('efe8d8')}))
    P('w3_mushroom', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "....KKKKK.......",
        "...KCcCCCK......", "..KCCCCcCCK.....", "..KKKKKKKKK.....", ".....KWK..KKK...",
        ".....KWK.KCcCK..", ".....KWK.KKKKK..", ".....KWK...KWK..", "....KKKKK.KKKK.."],
        {'K': K, 'C': hexc('5effd8'), 'c': hexc('e2fff6'), 'W': hexc('d6cfc2')}))
    # ---- world 4
    dish = Image.new('RGBA', (32, 32))
    d = ImageDraw.Draw(dish)
    d.rectangle((14, 18, 17, 29), fill=hexc('8a94a6'))
    d.rectangle((8, 28, 23, 31), fill=hexc('8a94a6'))
    d.pieslice((2, 2, 30, 30), 180, 360, fill=hexc('e8eef5'))
    d.pieslice((6, 6, 26, 26), 180, 360, fill=hexc('c8d0dc'))
    d.line([(16, 16), (16, 6)], fill=hexc('6c7689'))
    d.rectangle((15, 4, 17, 6), fill=hexc('ff9a2e'))
    P('w4_dish', add_outline_img(dish))
    P('w4_crystal', from_ascii([
        "................", "................", "................", "................",
        "................", "........K.......", ".......KCK......", "......KCcCK.....",
        "..K...KCcCK.....", ".KCK..KCccK..K..", ".KCcK.KCcCK.KCK.", "KCcCK.KCcCKKCcK.",
        "KCccKKCccCKKCcK.", "KCccKKCccCKKCcCK", "KKKKKKKKKKKKKKKK", "................"],
        {'K': K, 'C': hexc('b46cff'), 'c': hexc('e2c4ff')}))
    P('w4_beacon', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "......KKKK......", ".....KRRWRK.....",
        ".....KRRRRK.....", "......KKKK......", "......KMMK......", "......KMMK......",
        "......KMMK......", ".....KMMMMK.....", "....KMMMMMMK....", "....KKKKKKKK...."],
        {'K': K, 'R': hexc('ff3355'), 'W': hexc('ffd0d8'), 'M': hexc('8a94a6')}))
    P('w4_rock', from_ascii([
        "................", "................", "................", "................",
        "................", "................", "................", "................",
        "................", "................", "......KKKK......", "....KKLLLLKK....",
        "...KLLGGGLLGK...", "..KLGGGGKGGGGK..", "..KGGGGGGGGGgK..", "..KKKKKKKKKKKK.."],
        {'K': K, 'L': hexc('a7b4c6'), 'G': hexc('7c879b'), 'g': hexc('5a6478')}))


def add_outline_img(img):
    from pixel import add_outline
    return add_outline(img)


# ------------------------------------------------------------- backgrounds
W, H = 640, 360


def vgrad(top, bottom, h=H, w=W):
    img = Image.new('RGBA', (w, h))
    d = ImageDraw.Draw(img)
    steps = 24  # banded gradient = pixel-art look
    for i in range(steps):
        c = mix(top, bottom, i / (steps - 1))
        y0 = int(i * h / steps)
        y1 = int((i + 1) * h / steps)
        d.rectangle((0, y0, w, y1), fill=c)
    return img


def hills(img, base_y, amp, col, seed, freq=1, detail=None):
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    ph = [r.random() * 6.28 for _ in range(3)]
    for x in range(W):
        t = x / W * 2 * math.pi
        y = base_y - amp * (0.6 * math.sin(freq * t + ph[0]) + 0.3 * math.sin(3 * freq * t + ph[1]) +
                            0.1 * math.sin(7 * t + ph[2]))
        d.line([(x, int(y)), (x, H)], fill=col)
        if detail:
            d.point((x, int(y)), fill=detail)


def clouds(img, seed, col, count=6, ymax=150):
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    for _ in range(count):
        cx, cy = r.randint(0, W), r.randint(20, ymax)
        w = r.randint(40, 90)
        for i in range(5):
            ox = r.randint(-w // 2, w // 2)
            rr = r.randint(8, 16)
            for dx in (0, W, -W):
                d.ellipse((cx + ox - rr + dx, cy - rr // 1.5, cx + ox + rr + dx, cy + rr // 2), fill=col)


def stars(img, seed, n, cols):
    p = img.load()
    r = random.Random(seed)
    for _ in range(n):
        x, y = r.randint(0, W - 1), r.randint(0, H - 1)
        c = r.choice(cols)
        p[x, y] = c
        if r.random() < 0.08 and 0 < x < W - 1 and 0 < y < H - 1:
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                p[x + dx, y + dy] = shade(c, 0.6)


def save_bg(img, name):
    img.save(os.path.join(BG, name + '.png'))


def town_layer(seed):
    img = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(img)
    r = random.Random(seed)
    x = 0
    wall_cols = [hexc('f2b880'), hexc('e88a7a'), hexc('f5d58a'), hexc('a8c8e8'), hexc('c9a6e0')]
    while x < W:
        kind = r.random()
        if x > 240 and x < 300:
            # school with clock tower
            bw = 120
            base = 250
            d.rectangle((x, base - 70, x + bw, H), fill=hexc('d9675a'))
            d.rectangle((x + 45, base - 120, x + 75, base - 70), fill=hexc('c4564a'))
            d.polygon([(x + 40, base - 120), (x + 60, base - 145), (x + 80, base - 120)], fill=hexc('5a3a5a'))
            d.ellipse((x + 50, base - 112, x + 70, base - 92), fill=hexc('fdf6e3'), outline=OUTLINE)
            d.line([(x + 60, base - 102), (x + 60, base - 109)], fill=OUTLINE)
            d.line([(x + 60, base - 102), (x + 65, base - 102)], fill=OUTLINE)
            for wx in range(x + 8, x + bw - 10, 18):
                for wy in (base - 60, base - 35):
                    d.rectangle((wx, wy, wx + 9, wy + 12), fill=hexc('8fd3ff'))
                    d.line([(wx, wy + 6), (wx + 9, wy + 6)], fill=hexc('fdf6e3'))
            d.rectangle((x + 52, base - 10, x + 68, H), fill=hexc('6b3f24'))
            x += bw + 10
            continue
        bw = r.randint(44, 70)
        bh = r.randint(50, 90)
        base = 250
        col = r.choice(wall_cols)
        d.rectangle((x, base - bh, x + bw, H), fill=col)
        d.rectangle((x + bw - 4, base - bh, x + bw, H), fill=shade(col, 0.85))
        roof = shade(r.choice([hexc('c4564a'), hexc('5a6fa8'), hexc('6b4a3a')]), 1.0)
        d.polygon([(x - 5, base - bh), (x + bw // 2, base - bh - 26), (x + bw + 5, base - bh)], fill=roof)
        for wx in range(x + 7, x + bw - 10, 16):
            for wy in range(base - bh + 10, base - 12, 20):
                d.rectangle((wx, wy, wx + 8, wy + 10), fill=hexc('fff2a8') if r.random() < 0.3 else hexc('8fd3ff'))
        d.rectangle((x + bw // 2 - 5, base - 18, x + bw // 2 + 5, H), fill=hexc('6b3f24'))
        x += bw + r.randint(6, 20)
    # trees in front
    for i in range(10):
        tx = r.randint(0, W)
        for dx in (0, -W, W):
            d.rectangle((tx + dx - 2, 235, tx + dx + 2, H), fill=hexc('6b4a2e'))
            d.ellipse((tx + dx - 14, 205, tx + dx + 14, 242), fill=hexc('4fae4a'))
    d.rectangle((0, 252, W, H), fill=hexc('6fbf4f'))
    d.rectangle((0, 252, W, 254), fill=hexc('8ee06a'))
    return img


def build_backgrounds():
    # WORLD 1 --------------------------------------------------------------
    sky = vgrad(hexc('5fb4f0'), hexc('d8f2ff'))
    d = ImageDraw.Draw(sky)
    d.ellipse((520, 30, 572, 82), fill=hexc('fff6b0'))
    d.ellipse((526, 36, 566, 76), fill=hexc('ffe066'))
    clouds(sky, 3, hexc('ffffff'), 7)
    save_bg(sky, 'w1_0')
    far = Image.new('RGBA', (W, H))
    hills(far, 230, 26, hexc('9ad98a'), 11, 2, hexc('b8eaa8'))
    hills(far, 262, 20, hexc('7cc76c'), 12, 3, hexc('9ad98a'))
    save_bg(far, 'w1_1')
    save_bg(town_layer(5), 'w1_2')

    # WORLD 2 --------------------------------------------------------------
    sky = vgrad(hexc('0a0620'), hexc('3a1060'))
    stars(sky, 7, 160, [hexc('ffffff'), hexc('2ef2ff'), hexc('ff9af0')])
    d = ImageDraw.Draw(sky)
    for i in range(12):  # big neon sun with scanlines
        y = 120 + i * 6
        d.rectangle((260, y, 380, y + 3), fill=mix(hexc('ffd23f'), hexc('ff2bd6'), i / 11))
    save_bg(sky, 'w2_0')
    far = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(far)
    r = random.Random(21)
    x = 0
    while x < W:
        bw, bh = r.randint(26, 50), r.randint(90, 200)
        d.rectangle((x, H - bh, x + bw, H), fill=hexc('1a1240'))
        for wy in range(H - bh + 6, H, 8):
            for wx in range(x + 4, x + bw - 4, 6):
                if r.random() < 0.35:
                    d.rectangle((wx, wy, wx + 2, wy + 3), fill=r.choice([hexc('2ef2ff'), hexc('ff2bd6'), hexc('6b4bb8')]))
        x += bw + r.randint(2, 8)
    save_bg(far, 'w2_1')
    near = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(near)
    x = 0
    r = random.Random(23)
    while x < W:
        bw, bh = r.randint(50, 90), r.randint(60, 140)
        top = H - bh
        d.rectangle((x, top, x + bw, H), fill=hexc('231a4f'))
        d.rectangle((x, top, x + bw, top + 2), fill=hexc('ff2bd6'))
        d.rectangle((x, top, x + 1, H), fill=hexc('3d2b7a'))
        if r.random() < 0.6:
            sx = x + r.randint(6, max(7, bw - 30))
            d.rectangle((sx, top + 14, sx + 24, top + 26), outline=r.choice([hexc('2ef2ff'), hexc('ffd23f'), hexc('5effa0')]))
        for wy in range(top + 34, H, 14):
            for wx in range(x + 6, x + bw - 6, 12):
                if r.random() < 0.5:
                    d.rectangle((wx, wy, wx + 6, wy + 6), fill=hexc('3d2b7a'))
        x += bw + r.randint(14, 40)
    save_bg(near, 'w2_2')

    # WORLD 3 --------------------------------------------------------------
    sky = vgrad(hexc('2a1d4a'), hexc('f0956a'))
    d = ImageDraw.Draw(sky)
    d.ellipse((90, 60, 150, 120), fill=hexc('ffd9a8'))
    stars(sky, 31, 50, [hexc('ffe6c8')])
    clouds(sky, 33, hexc('c87a8a'), 5, 140)
    save_bg(sky, 'w3_0')
    far = Image.new('RGBA', (W, H))
    hills(far, 220, 50, hexc('5a3a6a'), 41, 2, hexc('6e4a80'))
    d = ImageDraw.Draw(far)
    # castle silhouette
    cx, base = 420, 210
    d.rectangle((cx, base - 60, cx + 120, H), fill=hexc('3e2850'))
    for tx in (cx - 10, cx + 50, cx + 115):
        d.rectangle((tx, base - 100, tx + 22, H), fill=hexc('3e2850'))
        d.polygon([(tx - 4, base - 100), (tx + 11, base - 125), (tx + 26, base - 100)], fill=hexc('2e1d40'))
        d.rectangle((tx + 8, base - 85, tx + 13, base - 75), fill=hexc('ffb347'))
    for bx in range(cx, cx + 120, 10):
        d.rectangle((bx, base - 66, bx + 5, base - 60), fill=hexc('3e2850'))
    save_bg(far, 'w3_1')
    near = Image.new('RGBA', (W, H))
    hills(near, 290, 18, hexc('2e2236'), 43, 3)
    d = ImageDraw.Draw(near)
    r = random.Random(44)
    for i in range(7):
        x = r.randint(0, W)
        h = r.randint(40, 90)
        for dx in (0, W, -W):
            d.rectangle((x + dx, 290 - h, x + dx + 14, 300), fill=hexc('3a2e44'))
            d.rectangle((x + dx - 3, 290 - h, x + dx + 17, 290 - h + 5), fill=hexc('3a2e44'))
    for i in range(9):  # dead trees
        x = r.randint(0, W)
        for dx in (0, W, -W):
            d.line([(x + dx, 300), (x + dx, 240)], fill=hexc('241a2c'), width=3)
            d.line([(x + dx, 260), (x + dx - 12, 245)], fill=hexc('241a2c'), width=2)
            d.line([(x + dx, 252), (x + dx + 10, 238)], fill=hexc('241a2c'), width=2)
    save_bg(near, 'w3_2')
    # cave variant
    cave = vgrad(hexc('0c0a14'), hexc('1e1828'))
    d = ImageDraw.Draw(cave)
    r = random.Random(51)
    for i in range(40):
        x, y = r.randint(0, W), r.randint(0, H)
        rr = r.randint(6, 30)
        d.ellipse((x - rr, y - rr // 2, x + rr, y + rr // 2), fill=hexc('231c30'))
    save_bg(cave, 'w3c_0')
    far = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(far)
    for i in range(18):  # stalactites
        x = r.randint(0, W)
        w = r.randint(8, 22)
        h = r.randint(30, 110)
        for dx in (0, W, -W):
            d.polygon([(x + dx - w, 0), (x + dx + w, 0), (x + dx, h)], fill=hexc('2b2238'))
            d.polygon([(x + dx - w, H), (x + dx + w, H), (x + dx, H - h // 2)], fill=hexc('2b2238'))
    for i in range(30):  # glowing crystals
        x, y = r.randint(0, W - 4), r.randint(40, H - 40)
        d.polygon([(x, y + 6), (x + 2, y), (x + 4, y + 6)], fill=r.choice([hexc('5effd8'), hexc('b46cff')]))
    save_bg(far, 'w3c_1')
    near = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(near)
    for i in range(10):
        x = r.randint(0, W)
        w = r.randint(16, 30)
        h = r.randint(60, 140)
        for dx in (0, W, -W):
            d.polygon([(x + dx - w, 0), (x + dx + w, 0), (x + dx, h)], fill=hexc('1a1424'))
    save_bg(near, 'w3c_2')

    # WORLD 4 --------------------------------------------------------------
    sky = vgrad(hexc('02010a'), hexc('140a2e'))
    stars(sky, 61, 420, [hexc('ffffff'), hexc('b6d8ff'), hexc('ffe6c8'), hexc('8890b0')])
    d = ImageDraw.Draw(sky)
    # nebula blobs
    neb = Image.new('RGBA', (W, H))
    nd = ImageDraw.Draw(neb)
    r = random.Random(62)
    for i in range(30):
        x, y = r.randint(100, 560), r.randint(40, 200)
        rr = r.randint(20, 60)
        nd.ellipse((x - rr, y - rr // 2, x + rr, y + rr // 2), fill=(180, 80, 255, 18))
    sky = Image.alpha_composite(sky, neb)
    save_bg(sky, 'w4_0')
    far = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(far)
    # planet with ring
    d.ellipse((380, 50, 520, 190), fill=hexc('e07a4a'))
    d.ellipse((380, 50, 520, 190), outline=hexc('7a3020'))
    for i in range(6):
        y = 70 + i * 20
        d.arc((380, 50, 520, 190), 0, 360, fill=hexc('c4603a'))
        d.line([(395 + i * 3, y), (505 - i * 3, y + 6)], fill=hexc('f2a070'), width=3)
    d.ellipse((350, 105, 550, 135), outline=hexc('ffd9a8'), width=3)
    d.ellipse((150, 230, 180, 260), fill=hexc('8fb8ff'))
    d.ellipse((154, 234, 170, 250), fill=hexc('c4dcff'))
    save_bg(far, 'w4_1')
    near = Image.new('RGBA', (W, H))
    d = ImageDraw.Draw(near)
    r = random.Random(63)
    x = 0
    while x < W:
        bw = r.randint(40, 80)
        bh = r.randint(40, 110)
        top = H - bh
        d.rectangle((x, top, x + bw, H), fill=hexc('2a3048'))
        d.rectangle((x, top, x + bw, top + 3), fill=hexc('4a5478'))
        for wx in range(x + 6, x + bw - 6, 10):
            if r.random() < 0.5:
                d.rectangle((wx, top + 10, wx + 4, top + 13), fill=hexc('ff9a2e') if r.random() < 0.4 else hexc('4fa8ff'))
        if r.random() < 0.5:
            ax = x + bw // 2
            d.line([(ax, top), (ax, top - 30)], fill=hexc('4a5478'))
            d.rectangle((ax - 1, top - 32, ax + 1, top - 30), fill=hexc('ff3355'))
        x += bw + r.randint(20, 60)
    save_bg(near, 'w4_2')

    # Menu / map backdrop: time vortex
    vort = vgrad(hexc('0d0624'), hexc('2b1458'))
    d = ImageDraw.Draw(vort)
    cx, cy = W // 2, H // 2
    cols = [hexc('3f8cff'), hexc('ff2bd6'), hexc('ffb347'), hexc('b46cff')]
    for i in range(260):
        a = i * 0.21
        rr = 4 + i * 1.15
        x = cx + math.cos(a) * rr
        y = cy + math.sin(a) * rr * 0.6
        c = cols[i % 4]
        d.rectangle((x, y, x + 2, y + 2), fill=c)
    stars(vort, 71, 200, [hexc('ffffff'), hexc('b6d8ff')])
    save_bg(vort, 'vortex')


if __name__ == '__main__':
    build_tiles()
    build_props()
    build_backgrounds()
    print('world ok')
