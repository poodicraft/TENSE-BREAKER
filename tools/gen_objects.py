"""Generates items, projectiles, effects, UI pieces, bosses and the app icon."""
import os
import math
import random
from PIL import Image, ImageDraw
from pixel import hexc, mix, shade, OUTLINE, from_ascii, sheet, add_outline, override, shift

ROOT = os.path.join(os.path.dirname(__file__), '..')
SPR = os.path.join(ROOT, 'assets', 'sprites')
UI = os.path.join(ROOT, 'assets', 'ui')
for d in (SPR, UI):
    os.makedirs(d, exist_ok=True)
K = OUTLINE


def save(img, name, folder=SPR):
    img.save(os.path.join(folder, name + '.png'))


# ------------------------------------------------------------------ items
def build_items():
    pal = {'K': K, 'Y': hexc('ffd23f'), 'y': hexc('c99a1c'), 'W': hexc('fff7c2'), 'O': hexc('a8740f')}
    coin = [
        ["....KKKK....", "..KKYYYYKK..", ".KYYWWYYyyK.", ".KYWYYYYOyK.", "KYYWYYYYYOyK", "KYYWYYYYYOyK",
         "KYYYYYYYYOyK", "KYYYYYYYYOyK", ".KYYYYYYOyK.", ".KyYYYYOOyK.", "..KKyyyyKK..", "....KKKK...."],
        ["....KKKK....", "...KYYYyK...", "..KYWWYYyK..", "..KYWYYOyK..", ".KYWYYYYOyK.", ".KYWYYYYOyK.",
         ".KYYYYYYOyK.", ".KYYYYYYOyK.", "..KYYYYOyK..", "..KyYYOOyK..", "...KyyyyK...", "....KKKK...."],
        [".....KK.....", ".....KYK....", "....KWYK....", "....KWYK....", "....KWYK....", "....KWYK....",
         "....KYYK....", "....KYYK....", "....KYOK....", "....KYOK....", ".....KYK....", ".....KK....."],
    ]
    frames = [from_ascii(c, pal) for c in coin]
    frames.append(frames[1].transpose(Image.FLIP_LEFT_RIGHT))
    big = [Image.new('RGBA', (16, 16)) for _ in frames]
    for b, f in zip(big, frames):
        b.paste(f, (2, 2), f)
    save(sheet(big), 'coin')

    # Time shard: hourglass crystal with colour cycle
    shard_rows = [
        "....KKKKKKKK....", "...KYYYYYYYYK...", "....KCCCCCCK....", ".....KCWCCK.....",
        "......KCCK......", ".......KK.......", "......KCCK......", ".....KCCCCK.....",
        "....KCCWCCCK....", "...KCCCCCCCCK...", "...KYYYYYYYYK...", "....KKKKKKKK....",
    ]
    cols = ['5effd8', '7fb8ff', 'd08cff', 'ff8ad8']
    frames = []
    for c in cols:
        im = from_ascii(shard_rows, {'K': K, 'Y': hexc('ffd23f'), 'C': hexc(c), 'W': hexc('ffffff')})
        b = Image.new('RGBA', (16, 16))
        b.paste(im, (0, 2), im)
        frames.append(b)
    save(sheet(frames), 'shard')

    heart_rows = [
        "................", "..KKKK....KKKK..", ".KRRRRK..KRRRRK.", "KRWWRRRKKRRRRrRK",
        "KRWRRRRRRRRRRrRK", "KRRRRRRRRRRRRrRK", "KRRRRRRRRRRRrrRK", ".KRRRRRRRRRRrRK.",
        "..KRRRRRRRRrRK..", "...KRRRRRRrRK...", "....KRRRRrRK....", ".....KRRrRK.....",
        "......KRRK......", ".......KK.......", "................", "................"]
    hp = {'K': K, 'R': hexc('ff3b5c'), 'r': hexc('b81d3f'), 'W': hexc('ffd6de')}
    h1 = from_ascii(heart_rows, hp)
    h2 = h1.resize((14, 14), Image.NEAREST)
    h2b = Image.new('RGBA', (16, 16))
    h2b.paste(h2, (1, 1), h2)
    save(sheet([h1, h2b]), 'heart')

    # HUD hearts: full / empty
    he = from_ascii(heart_rows, {'K': K, 'R': hexc('3a2840'), 'r': hexc('2a1c30'), 'W': hexc('4a3850')})
    save(sheet([h1, he]), 'hud_heart', UI)

    # Checkpoint beacon (16x32): inactive, active A, active B
    def beacon(glow, t):
        im = Image.new('RGBA', (16, 32))
        d = ImageDraw.Draw(im)
        d.rectangle((7, 12, 8, 29), fill=hexc('8a94a6'))
        d.rectangle((4, 28, 11, 31), fill=hexc('5a6478'))
        d.rectangle((3, 1, 12, 2), fill=hexc('ffd23f') if glow else hexc('8a94a6'))
        d.rectangle((3, 12, 12, 13), fill=hexc('ffd23f') if glow else hexc('8a94a6'))
        sand = hexc('5effd8') if glow else hexc('6c7689')
        d.polygon([(4, 3), (11, 3), (8, 7), (7, 7)], fill=sand if t == 0 else shade(sand, 0.6))
        d.polygon([(7, 8), (8, 8), (11, 11), (4, 11)], fill=shade(sand, 0.6) if t == 0 else sand)
        d.line([(4, 3), (7, 7), (4, 11)], fill=hexc('dfe7f2'))
        d.line([(11, 3), (8, 7), (11, 11)], fill=hexc('dfe7f2'))
        return add_outline(im)
    save(sheet([beacon(False, 0), beacon(True, 0), beacon(True, 1)]), 'checkpoint')

    # Exit portal 32x48, 4 frames of a swirling rift
    frames = []
    for f in range(4):
        im = Image.new('RGBA', (32, 48))
        d = ImageDraw.Draw(im)
        d.ellipse((1, 1, 30, 46), fill=hexc('2b1458'))
        for i in range(60):
            a = i * 0.45 + f * 0.8
            rr = 2 + i * 0.22
            x = 16 + math.cos(a) * rr
            y = 24 + math.sin(a) * rr * 1.5
            c = [hexc('ffffff'), hexc('5effd8'), hexc('b46cff'), hexc('ff8ad8')][i % 4]
            d.rectangle((x, y, x + 1, y + 1), fill=c)
        d.ellipse((1, 1, 30, 46), outline=hexc('ffd23f'))
        d.ellipse((2, 2, 29, 45), outline=hexc('b46cff'))
        frames.append(add_outline(im))
    save(sheet(frames), 'portal')

    # Grammar gate (16x48): locked gate and timed gate
    def gate(timed):
        im = Image.new('RGBA', (16, 48))
        d = ImageDraw.Draw(im)
        body = hexc('c4564a') if timed else hexc('4a5aa8')
        light = shade(body, 1.35)
        dark = shade(body, 0.6)
        d.rectangle((0, 0, 15, 47), fill=dark)
        d.rectangle((1, 1, 14, 46), fill=body)
        d.rectangle((1, 1, 2, 46), fill=light)
        for y in (12, 24, 36):
            d.line([(1, y), (14, y)], fill=dark)
        d.rectangle((3, 17, 12, 30), fill=hexc('1a1423'))
        sym = hexc('ffd23f')
        if timed:
            d.ellipse((4, 18, 11, 25), outline=sym)
            d.line([(7, 21), (7, 19)], fill=sym)
            d.line([(7, 21), (9, 22)], fill=sym)
            d.rectangle((5, 27, 10, 28), fill=hexc('ff6a3d'))
        else:
            q = ["KYYK", "...Y", "..Y.", "..Y.", "....", "..Y."]
            for yy, row in enumerate(q):
                for xx, ch in enumerate(row):
                    if ch == 'Y':
                        d.point((5 + xx, 19 + yy), fill=sym)
            d.point((5, 19), fill=sym)
            d.point((6, 18), fill=sym)
            d.point((7, 18), fill=sym)
            d.point((8, 18), fill=sym)
        d.rectangle((0, 0, 15, 47), outline=K)
        return im
    save(gate(False), 'gate')
    save(gate(True), 'gate_timed')

    # Bridge crystal on pedestal (16x32), 2 frames + used state
    def pedestal(phase, used=False):
        im = Image.new('RGBA', (16, 32))
        d = ImageDraw.Draw(im)
        d.rectangle((3, 22, 12, 31), fill=hexc('8a94a6'))
        d.rectangle((3, 22, 12, 23), fill=hexc('c8d0dc'))
        d.rectangle((1, 29, 14, 31), fill=hexc('5a6478'))
        cy = 10 + (1 if phase else 0)
        col = hexc('6c7689') if used else hexc('ffd23f')
        d.polygon([(8, cy - 8), (13, cy), (8, cy + 8), (3, cy)], fill=col)
        d.polygon([(8, cy - 8), (8, cy + 8), (3, cy)], fill=shade(col, 1.3))
        d.point((7, cy - 3), fill=hexc('ffffff'))
        return add_outline(im)
    save(sheet([pedestal(0), pedestal(1), pedestal(0, True)]), 'bridge_switch')

    chest_c = [
        "................", "................", "..KKKKKKKKKKKK..", ".KBBBBBBBBBBBBK.",
        ".KBbbbbbbbbbbBK.", ".KYYYYYYYYYYYYK.", ".KKKKKKYKKKKKKK.", ".KBBBBKYKBBBBBK.",
        ".KBbbbKKKbbbbBK.", ".KBbbbbbbbbbbBK.", ".KBbbbbbbbbbbBK.", ".KYYYYYYYYYYYYK.",
        ".KBBBBBBBBBBBBK.", ".KKKKKKKKKKKKKK.", "................", "................"]
    chest_o = [
        "..KKKKKKKKKKKK..", ".KBBBBBBBBBBBBK.", ".KBbbbbbbbbbbBK.", ".KYYYYYYYYYYYYK.",
        ".KKKKKKKKKKKKKK.", ".KWWWYWWYWWWYWK.", ".KKKKKKKKKKKKKK.", ".KBBBBBBBBBBBBK.",
        ".KBbbbbbbbbbbBK.", ".KBbbbbbbbbbbBK.", ".KBbbbbbbbbbbBK.", ".KYYYYYYYYYYYYK.",
        ".KBBBBBBBBBBBBK.", ".KKKKKKKKKKKKKK.", "................", "................"]
    cp = {'K': K, 'B': hexc('a8682f'), 'b': hexc('7a4a22'), 'Y': hexc('ffd23f'), 'W': hexc('fff7c2')}
    save(sheet([from_ascii(chest_c, cp), from_ascii(chest_o, cp)]), 'chest')

    scroll = [
        "................", "..KKKKKKKKKKK...", ".KWWWWWWWWWWWK..", ".KWKKKKKKKKWWK..",
        "..KYYYYYYYYYK...", "..KYyyyyyyyYK...", "..KYYYYYYYYYK...", "..KYyyyyyYYYK...",
        "..KYYYYYYYYYK...", "..KYyyyyyyyYK...", "..KYYYYYYYYYK...", ".KWWWWWWWWWWWK..",
        ".KWKKKKKKKKWWK..", "..KKKKKKKKKKK...", "................", "................"]
    sp = {'K': K, 'W': hexc('fff7c2'), 'Y': hexc('ffd23f'), 'y': hexc('a8740f')}
    s1 = from_ascii(scroll, sp)
    save(sheet([s1, shift(s1, 0, -1)]), 'scroll')

    spring_a = [
        "................", "................", "................", "................",
        "................", "................", "................", "................",
        "................", "..KKKKKKKKKKKK..", "..KRRRRRRRRRRK..", "..KKKKKKKKKKKK..",
        "....KWWWWWWK....", "...KKKKKKKKKK...", "..KMMMMMMMMMMK..", "..KKKKKKKKKKKK.."]
    spring_b = [
        "................", "................", "................", "..KKKKKKKKKKKK..",
        "..KRRRRRRRRRRK..", "..KKKKKKKKKKKK..", "....KWWWWWWK....", ".....KWWWWK.....",
        "....KWWWWWWK....", ".....KWWWWK.....", "....KWWWWWWK....", ".....KWWWWK.....",
        "....KWWWWWWK....", "...KKKKKKKKKK...", "..KMMMMMMMMMMK..", "..KKKKKKKKKKKK.."]
    spp = {'K': K, 'R': hexc('ff4d6d'), 'W': hexc('dfe7f2'), 'M': hexc('6c7689')}
    save(sheet([from_ascii(spring_a, spp), from_ascii(spring_b, spp)]), 'spring')

    # laser emitter (16x16)
    em = Image.new('RGBA', (16, 16))
    d = ImageDraw.Draw(em)
    d.rectangle((2, 0, 13, 7), fill=hexc('5b6488'))
    d.rectangle((5, 7, 10, 10), fill=hexc('393f5c'))
    d.rectangle((6, 10, 9, 11), fill=hexc('ff2bd6'))
    save(add_outline(em), 'laser_emitter')


# ------------------------------------------------------------- projectiles
def build_projectiles():
    def orb(size, c1, c2, c3):
        im = Image.new('RGBA', (size, size))
        d = ImageDraw.Draw(im)
        d.ellipse((0, 0, size - 1, size - 1), fill=c1)
        d.ellipse((1, 1, size - 3, size - 3), fill=c2)
        d.ellipse((2, 2, size // 2, size // 2), fill=c3)
        return im
    save(sheet([orb(8, hexc('1aa6b8'), hexc('2ef2ff'), hexc('ffffff')), orb(8, hexc('ff2bd6'), hexc('ff8af0'), hexc('ffffff'))]), 'bolt')
    save(sheet([orb(8, hexc('c43b1a'), hexc('ff8a2e'), hexc('ffe066')), orb(8, hexc('ff6a3d'), hexc('ffd23f'), hexc('ffffff'))]), 'fireball')
    save(sheet([orb(8, hexc('7136c4'), hexc('b46cff'), hexc('ffffff')), orb(8, hexc('4fa8ff'), hexc('b6fbff'), hexc('ffffff'))]), 'plasma')
    # gear 16x16
    g = Image.new('RGBA', (16, 16))
    d = ImageDraw.Draw(g)
    for i in range(8):
        a = i * math.pi / 4
        x, y = 8 + math.cos(a) * 6, 8 + math.sin(a) * 6
        d.rectangle((x - 1.5, y - 1.5, x + 1.5, y + 1.5), fill=hexc('a7b1bf'))
    d.ellipse((2, 2, 13, 13), fill=hexc('c8d0dc'))
    d.ellipse((5, 5, 10, 10), fill=hexc('6c7689'))
    d.ellipse((6, 6, 9, 9), fill=(0, 0, 0, 0))
    save(add_outline(g), 'gear')
    # sound ring
    r = Image.new('RGBA', (12, 12))
    d = ImageDraw.Draw(r)
    d.ellipse((0, 0, 11, 11), outline=hexc('ffd23f'), width=2)
    d.ellipse((3, 3, 8, 8), outline=hexc('fff7c2'))
    save(r, 'ring')
    # shockwave 16x8
    s = Image.new('RGBA', (16, 10))
    d = ImageDraw.Draw(s)
    d.polygon([(0, 9), (4, 2), (8, 0), (12, 2), (15, 9)], fill=hexc('ffd23f'))
    d.polygon([(3, 9), (6, 4), (8, 3), (10, 4), (13, 9)], fill=hexc('fff7c2'))
    save(add_outline(s), 'shockwave')
    # pixel block 16x16 (glitch)
    b = Image.new('RGBA', (16, 16))
    d = ImageDraw.Draw(b)
    d.rectangle((0, 0, 15, 15), fill=hexc('ff2bd6'))
    d.rectangle((2, 2, 7, 7), fill=hexc('2ef2ff'))
    d.rectangle((8, 8, 13, 13), fill=hexc('ffd23f'))
    d.rectangle((0, 0, 15, 15), outline=K)
    save(b, 'glitch_block')
    # sword 8x24 pointing down
    sw = Image.new('RGBA', (8, 24))
    d = ImageDraw.Draw(sw)
    d.rectangle((3, 0, 4, 4), fill=hexc('6b4a2e'))
    d.rectangle((0, 5, 7, 6), fill=hexc('ffd23f'))
    d.polygon([(2, 7), (5, 7), (5, 20), (3, 23), (2, 20)], fill=hexc('dfe7f2'))
    d.line([(4, 8), (4, 20)], fill=hexc('8a94a6'))
    save(add_outline(sw), 'sword')
    # bone pillar 16x48
    bp = Image.new('RGBA', (16, 48))
    d = ImageDraw.Draw(bp)
    d.rectangle((4, 6, 11, 47), fill=hexc('efe8d8'))
    d.rectangle((9, 6, 11, 47), fill=hexc('b8ad96'))
    d.ellipse((1, 0, 8, 7), fill=hexc('efe8d8'))
    d.ellipse((7, 0, 14, 7), fill=hexc('efe8d8'))
    for y in range(12, 46, 9):
        d.line([(4, y), (11, y)], fill=hexc('b8ad96'))
    save(add_outline(bp), 'bone_pillar')
    # missile 16x8
    m = Image.new('RGBA', (16, 8))
    d = ImageDraw.Draw(m)
    d.rectangle((3, 2, 12, 5), fill=hexc('c8d0dc'))
    d.polygon([(12, 1), (15, 3), (15, 4), (12, 6)], fill=hexc('ff3355'))
    d.polygon([(3, 0), (6, 2), (3, 2)], fill=hexc('ff3355'))
    d.polygon([(3, 7), (6, 5), (3, 5)], fill=hexc('ff3355'))
    d.rectangle((0, 3, 2, 4), fill=hexc('ffd23f'))
    save(add_outline(m), 'missile')
    # bomb 12x12 (2 frames)
    fr = []
    for lit in (0, 1):
        bm = Image.new('RGBA', (12, 12))
        d = ImageDraw.Draw(bm)
        d.ellipse((1, 2, 10, 11), fill=hexc('3a3a5c'))
        d.ellipse((3, 4, 5, 6), fill=hexc('8a8ab0'))
        d.rectangle((5, 0, 6, 2), fill=hexc('ff3355') if lit else hexc('ffd23f'))
        fr.append(add_outline(bm))
    save(sheet(fr), 'bomb')
    # meteor 16x16
    me = Image.new('RGBA', (16, 16))
    d = ImageDraw.Draw(me)
    d.ellipse((5, 5, 14, 14), fill=hexc('8a6a5a'))
    d.ellipse((7, 7, 10, 10), fill=hexc('6a4a3a'))
    d.polygon([(0, 0), (8, 5), (5, 8)], fill=hexc('ff9a2e'))
    d.polygon([(2, 1), (7, 6), (6, 7)], fill=hexc('ffe066'))
    save(add_outline(me), 'meteor')
    # beam segment (vertical laser / boss laser) 8x8 repeated
    be = Image.new('RGBA', (8, 8))
    d = ImageDraw.Draw(be)
    d.rectangle((0, 0, 7, 7), fill=hexc('ff2bd6'))
    d.rectangle((2, 0, 5, 7), fill=hexc('ffb8f4'))
    d.rectangle((3, 0, 4, 7), fill=hexc('ffffff'))
    save(be, 'beam')
    # grammar crystal used in boss fights (16x16, 4 frames)
    fr = []
    for i, c in enumerate(['ffd23f', 'fff099', 'ffd23f', 'ffb020']):
        im = Image.new('RGBA', (16, 20))
        d = ImageDraw.Draw(im)
        cy = 10 + [0, -1, 0, 1][i]
        col = hexc(c)
        d.polygon([(8, cy - 9), (14, cy), (8, cy + 9), (2, cy)], fill=col)
        d.polygon([(8, cy - 9), (8, cy + 9), (2, cy)], fill=shade(col, 1.4))
        d.polygon([(8, cy - 4), (11, cy), (8, cy + 4), (5, cy)], fill=hexc('ffffff'))
        fr.append(add_outline(im))
    save(sheet(fr), 'boss_crystal')


# ------------------------------------------------------------------ effects
def build_effects():
    px = Image.new('RGBA', (4, 4), (255, 255, 255, 255))
    save(px, 'px4')
    sp = from_ascii(["..W..", "..W..", "WWWWW", "..W..", "..W.."], {'W': (255, 255, 255, 255)})
    save(sp, 'sparkle')
    # soft light 128x128 radial
    size = 128
    im = Image.new('RGBA', (size, size))
    p = im.load()
    for y in range(size):
        for x in range(size):
            dx, dy = (x - size / 2 + 0.5) / (size / 2), (y - size / 2 + 0.5) / (size / 2)
            d = math.sqrt(dx * dx + dy * dy)
            a = max(0.0, 1.0 - d)
            a = a * a
            # quantise to bands for pixel feel
            a = round(a * 6) / 6
            p[x, y] = (255, 255, 255, int(a * 255))
    save(im, 'light')
    # glow blob 32x32
    size = 32
    im = Image.new('RGBA', (size, size))
    p = im.load()
    for y in range(size):
        for x in range(size):
            dx, dy = (x - 15.5) / 16, (y - 15.5) / 16
            d = math.sqrt(dx * dx + dy * dy)
            a = max(0.0, 1 - d) ** 2
            p[x, y] = (255, 255, 255, int(a * 200))
    save(im, 'glow')


# ------------------------------------------------------------------ UI
def build_ui():
    def frame(fill, border, light, dark, size=24, m=4):
        im = Image.new('RGBA', (size, size))
        d = ImageDraw.Draw(im)
        d.rectangle((1, 1, size - 2, size - 2), fill=fill)
        d.rectangle((0, 2, 0, size - 3), fill=K)
        d.rectangle((size - 1, 2, size - 1, size - 3), fill=K)
        d.rectangle((2, 0, size - 3, 0), fill=K)
        d.rectangle((2, size - 1, size - 3, size - 1), fill=K)
        d.point((1, 1), fill=K)
        d.point((size - 2, 1), fill=K)
        d.point((1, size - 2), fill=K)
        d.point((size - 2, size - 2), fill=K)
        d.rectangle((2, 1, size - 3, 1), fill=border)
        d.rectangle((1, 2, 1, size - 3), fill=border)
        d.rectangle((size - 2, 2, size - 2, size - 3), fill=border)
        d.rectangle((2, size - 2, size - 3, size - 2), fill=border)
        d.rectangle((2, 2, size - 3, 2), fill=light)
        d.rectangle((2, size - 3, size - 3, size - 3), fill=dark)
        return im
    save(frame(hexc('1b1838'), hexc('ffd23f'), hexc('2c2860'), hexc('120f28')), 'panel', UI)
    save(frame(hexc('241f4a'), hexc('8b7fd8'), hexc('3a3378'), hexc('15122e')), 'panel_dark', UI)
    save(frame(hexc('3a3378'), hexc('8b7fd8'), hexc('5a52a8'), hexc('241f4a')), 'button', UI)
    save(frame(hexc('5a4fc4'), hexc('ffd23f'), hexc('7c72e0'), hexc('3a3378')), 'button_hover', UI)
    save(frame(hexc('ffd23f'), hexc('fff7c2'), hexc('fff099'), hexc('c99a1c')), 'button_pressed', UI)
    save(frame(hexc('2a2840'), hexc('4a4868'), hexc('34324e'), hexc('1e1c30')), 'button_disabled', UI)
    save(frame(hexc('1f6b3a'), hexc('5effa0'), hexc('2b8a4c'), hexc('124224')), 'button_correct', UI)
    save(frame(hexc('7a1f2e'), hexc('ff5d73'), hexc('9a2a3c'), hexc('4a1018')), 'button_wrong', UI)
    # icons 16x16
    ic = {}
    ic['coin'] = Image.open(os.path.join(SPR, 'coin.png')).crop((0, 0, 16, 16))
    ic['shard'] = Image.open(os.path.join(SPR, 'shard.png')).crop((0, 0, 16, 16))
    sh = Image.open(os.path.join(SPR, 'shard.png')).crop((0, 0, 16, 16)).convert('LA').convert('RGBA')
    p = sh.load()
    for y in range(16):
        for x in range(16):
            r_, g_, b_, a_ = p[x, y]
            if a_:
                p[x, y] = (r_ // 3 + 30, g_ // 3 + 25, b_ // 3 + 50, a_)
    ic['shard_empty'] = sh
    ic['lock'] = from_ascii([
        "................", "................", ".....KKKKKK.....", "....KMMMMMMK....",
        "...KMK....KMK...", "...KMK....KMK...", "...KMK....KMK...", "..KKKKKKKKKKKK..",
        "..KYYYYYYYYYYK..", "..KYYYYKKYYYYK..", "..KYYYYKKYYYYK..", "..KYYYYYKYYYYK..",
        "..KYYYYYYYYYYK..", "..KyyyyyyyyyyK..", "..KKKKKKKKKKKK..", "................"],
        {'K': K, 'M': hexc('a7b1bf'), 'Y': hexc('ffd23f'), 'y': hexc('c99a1c')})
    ic['star'] = from_ascii([
        "................", ".......KK.......", "......KYYK......", "......KYYK......",
        ".....KYYYYK.....", "KKKKKKYYYYKKKKKK", "KYYYYYYWYYYYYyyK", ".KYYYYYWYYYYYyK.",
        "..KYYYYYYYYYyK..", "...KYYYYYYYyK...", "...KYYYKKYYyK...", "..KYYYK..KYyyK..",
        "..KYYK....KyyK..", ".KYK........KyK.", ".KK..........KK.", "................"],
        {'K': K, 'Y': hexc('ffd23f'), 'y': hexc('c99a1c'), 'W': hexc('fff7c2')})
    ic['trophy'] = from_ascii([
        "................", "..KKKKKKKKKKKK..", ".KYKYYYYYYYYKYK.", "KYKKYWYYYYYYKKYK",
        "KYK.KYWYYYYyK.KK", ".KK.KYYYYYYyK.K.", "..KKKYYYYYyKKK..", ".....KYYYyK.....",
        "......KYyK......", "......KYyK......", ".....KYYyyK.....", "....KKKKKKKK....",
        "....KBBBBBBK....", "....KBWWWWBK....", "....KBBBBBBK....", "....KKKKKKKK...."],
        {'K': K, 'Y': hexc('ffd23f'), 'y': hexc('c99a1c'), 'W': hexc('fff7c2'), 'B': hexc('6b4a2e')})
    ic['xp'] = from_ascii([
        "................", "................", ".KKK.KKK.KKKKK..", ".KGK.KGK.KGGGGK.",
        ".KGGKGGK.KGKKGK.", "..KGGGK..KGKKGK.", "...KGK...KGGGGK.", "..KGGGK..KGKKKK.",
        ".KGGKGGK.KGK....", ".KGK.KGK.KGK....", ".KKK.KKK.KKK....", "................",
        "................", "................", "................", "................"],
        {'K': K, 'G': hexc('5effa0')})
    ic['clock'] = from_ascii([
        "................", ".....KKKKKK.....", "...KKWWWWWWKK...", "..KWWWWKWWWWWK..",
        "..KWWWWKWWWWWK..", ".KWWWWWKWWWWWWK.", ".KWWWWWKWWWWWWK.", ".KWWWWWKKKKWWWK.",
        ".KWWWWWWWWWWWWK.", ".KWWWWWWWWWWWWK.", "..KWWWWWWWWWWK..", "..KWWWWWWWWWWK..",
        "...KKWWWWWWKK...", ".....KKKKKK.....", "................", "................"],
        {'K': K, 'W': hexc('fdf6e3')})
    ic['hint'] = from_ascii([
        "................", ".....KKKKKK.....", "....KYYYYYYK....", "...KYYWWYYYYK...",
        "...KYWYYYYYYK...", "...KYYYYYYYYK...", "...KYYYYYYYYK...", "....KYYYYYYK....",
        ".....KYYYYK.....", ".....KKKKKK.....", ".....KMMMMK.....", ".....KKKKKK.....",
        ".....KMMMMK.....", "......KKKK......", "................", "................"],
        {'K': K, 'Y': hexc('ffe066'), 'W': hexc('ffffff'), 'M': hexc('a7b1bf')})
    ic['skull'] = from_ascii([
        "................", "....KKKKKKKK....", "...KWWWWWWWWK...", "..KWWWWWWWWWWK..",
        "..KWKKWWWWKKWK..", "..KWKKWWWWKKWK..", "..KWWWWKKWWWWK..", "...KWWWWWWWWK...",
        "....KWKWKWKK....", "....KKKKKKKK....", "................", "................",
        "................", "................", "................", "................"],
        {'K': K, 'W': hexc('efe8d8')})
    ic['heart'] = Image.open(os.path.join(SPR, 'heart.png')).crop((0, 0, 16, 16))
    for n, im in ic.items():
        save(im, 'icon_' + n, UI)
    # map node markers 16x16: locked, open, done, boss
    for name, col in (('node_open', 'ffd23f'), ('node_done', '5effa0'), ('node_locked', '6c7689'), ('node_boss', 'ff3b5c')):
        im = Image.new('RGBA', (16, 16))
        d = ImageDraw.Draw(im)
        d.ellipse((1, 1, 14, 14), fill=K)
        d.ellipse((2, 2, 13, 13), fill=hexc(col))
        d.ellipse((4, 4, 8, 8), fill=shade(hexc(col), 1.5))
        save(im, name, UI)


# ------------------------------------------------------------------ bosses
def eyes(d, x, y, angry=True, col=hexc('ffffff'), pupil=K, size=5, dx=1):
    d.rectangle((x, y, x + size, y + size), fill=col)
    d.rectangle((x + size // 2 + dx, y + 1, x + size // 2 + dx + 1, y + size - 1), fill=pupil)


def boss_routine(frame):
    """Mr. Routine - a giant grumpy alarm clock (World 1)."""
    im = Image.new('RGBA', (64, 64))
    d = ImageDraw.Draw(im)
    shake = {0: 0, 1: 1, 2: 2, 3: 0}[frame]
    # bells
    for bx in (10, 54):
        ox = bx + (shake if bx < 32 else -shake)
        d.ellipse((ox - 9, 2, ox + 9, 18), fill=hexc('ffd23f'))
        d.ellipse((ox - 6, 4, ox - 1, 9), fill=hexc('fff099'))
        d.rectangle((ox - 9, 14, ox + 9, 18), fill=hexc('c99a1c'))
    d.rectangle((29, 3, 34, 10), fill=hexc('6c7689'))
    d.ellipse((26, 0, 37, 6), fill=hexc('a7b1bf'))
    # legs
    lift = 2 if frame == 1 else 0
    d.rectangle((18, 52, 23, 60 - lift), fill=K)
    d.rectangle((40, 52, 45, 60), fill=K)
    d.rectangle((12, 58 - lift, 25, 63 - lift), fill=hexc('3b3b4f'))
    d.rectangle((38, 58, 51, 63), fill=hexc('3b3b4f'))
    # body
    d.ellipse((5, 9, 58, 60), fill=hexc('ef4b45'))
    d.ellipse((5, 9, 58, 60), outline=hexc('a8282c'))
    d.ellipse((8, 11, 30, 30), fill=hexc('ff7a70'))
    d.ellipse((12, 15, 51, 54), fill=hexc('fdf6e3'))
    d.ellipse((12, 15, 51, 54), outline=hexc('d8cfb8'))
    for i in range(12):
        a = i * math.pi / 6
        x, y = 31.5 + math.cos(a) * 17, 34.5 + math.sin(a) * 17
        d.rectangle((x - 0.5, y - 0.5, x + 0.5, y + 0.5), fill=hexc('8a7a6a'))
    if frame == 3:  # hurt: X eyes
        for ex in (20, 36):
            d.line([(ex, 25), (ex + 6, 31)], fill=K, width=2)
            d.line([(ex + 6, 25), (ex, 31)], fill=K, width=2)
        d.ellipse((26, 40, 37, 48), fill=K)
    else:
        eyes(d, 19, 25, size=6)
        eyes(d, 37, 25, size=6)
        d.line([(17, 21), (26, 25)], fill=K, width=2)
        d.line([(46, 21), (37, 25)], fill=K, width=2)
        if frame == 2:
            d.rectangle((22, 38, 41, 49), fill=K)
            d.rectangle((23, 39, 40, 41), fill=hexc('ffffff'))
            d.rectangle((26, 45, 37, 48), fill=hexc('ff4d6d'))
        else:
            d.rectangle((24, 42, 39, 45), fill=K)
            d.rectangle((25, 42, 38, 43), fill=hexc('ffffff'))
    # arms
    ay = 34 - (6 if frame == 2 else 0)
    d.rectangle((0, ay, 6, ay + 6), fill=hexc('ffffff'))
    d.rectangle((57, ay, 63, ay + 6), fill=hexc('ffffff'))
    return add_outline(im)


def boss_glitch(frame):
    """Glitch the Livestreamer - a floating neon TV robot (World 2)."""
    im = Image.new('RGBA', (64, 64))
    d = ImageDraw.Draw(im)
    # antenna
    d.line([(24, 2), (28, 10)], fill=hexc('8b95bd'), width=2)
    d.line([(40, 2), (36, 10)], fill=hexc('8b95bd'), width=2)
    d.rectangle((22, 0, 25, 3), fill=hexc('ff2bd6'))
    d.rectangle((39, 0, 42, 3), fill=hexc('2ef2ff'))
    # body/monitor
    d.rectangle((4, 10, 59, 48), fill=hexc('2a2f4a'))
    d.rectangle((4, 10, 59, 12), fill=hexc('5b6488'))
    d.rectangle((4, 10, 6, 48), fill=hexc('5b6488'))
    d.rectangle((9, 15, 54, 43), fill=hexc('ff2bd6'))
    scr = hexc('1a0d2e') if frame != 2 else hexc('3a0a1e')
    d.rectangle((11, 17, 52, 41), fill=scr)
    for y in range(17, 42, 2):
        d.line([(11, y), (52, y)], fill=shade(scr, 1.15))
    if frame == 3:
        r = random.Random(5)
        for i in range(160):
            x, y = r.randint(11, 51), r.randint(17, 40)
            d.point((x, y), fill=r.choice([hexc('ffffff'), hexc('8b95bd'), hexc('2ef2ff')]))
    else:
        ec = hexc('2ef2ff') if frame != 2 else hexc('ff3355')
        blink = frame == 1
        for ex in (18, 37):
            if blink:
                d.rectangle((ex, 26, ex + 8, 27), fill=ec)
            else:
                d.rectangle((ex, 22, ex + 8, 30), fill=ec)
                d.rectangle((ex + 2, 24, ex + 4, 26), fill=hexc('ffffff'))
        if frame == 2:
            d.polygon([(16, 20), (27, 24), (16, 24)], fill=scr)
            d.polygon([(47, 20), (36, 24), (47, 24)], fill=scr)
            d.rectangle((22, 34, 41, 38), fill=ec)
        else:
            d.line([(24, 35), (28, 37), (35, 37), (39, 35)], fill=ec, width=2)
    # base and thruster
    d.rectangle((20, 48, 43, 53), fill=hexc('393f5c'))
    fl = [hexc('2ef2ff'), hexc('b6fbff')]
    h = 8 if frame % 2 == 0 else 11
    d.polygon([(24, 54), (39, 54), (31, 54 + h)], fill=fl[0])
    d.polygon([(28, 54), (35, 54), (31, 52 + h)], fill=fl[1])
    # arms
    d.rectangle((0, 28, 4, 34), fill=hexc('5b6488'))
    d.rectangle((59, 28, 63, 34), fill=hexc('5b6488'))
    return add_outline(im)


def boss_king(frame):
    """King Yesterday - a ghostly skeleton king (World 3)."""
    im = Image.new('RGBA', (64, 72))
    d = ImageDraw.Draw(im)
    # cape (wispy bottom)
    sway = [0, 2, -2, 0][frame]
    pts = [(14, 30), (50, 30), (56, 62), (48, 58 + sway), (40, 68), (32, 60), (24, 68 - sway), (16, 58), (8, 62)]
    d.polygon(pts, fill=hexc('5a2a8a'))
    d.polygon([(18, 30), (30, 30), (28, 60), (20, 64)], fill=hexc('7a44b0'))
    d.polygon([(30, 32), (34, 32), (36, 46), (28, 46)], fill=hexc('ffd23f'))
    # skull
    d.ellipse((16, 6, 48, 36), fill=hexc('efe8d8'))
    d.ellipse((18, 8, 30, 20), fill=hexc('ffffff'))
    d.rectangle((22, 30, 42, 38), fill=hexc('efe8d8'))
    for x in range(24, 41, 4):
        d.line([(x, 33), (x, 38)], fill=hexc('8a7a6a'))
    glow = hexc('ff3b3b') if frame == 2 else hexc('5effd8')
    if frame == 3:
        d.line([(21, 17), (29, 24)], fill=K, width=2)
        d.line([(29, 17), (21, 24)], fill=K, width=2)
        d.line([(35, 17), (43, 24)], fill=K, width=2)
        d.line([(43, 17), (35, 24)], fill=K, width=2)
    else:
        d.ellipse((20, 16, 30, 26), fill=K)
        d.ellipse((34, 16, 44, 26), fill=K)
        d.rectangle((24, 20, 26, 22), fill=glow)
        d.rectangle((38, 20, 40, 22), fill=glow)
    d.polygon([(31, 26), (33, 26), (32, 29)], fill=K)
    # crown
    d.polygon([(16, 10), (16, 0), (22, 6), (27, -2), (32, 5), (37, -2), (42, 6), (48, 0), (48, 10)], fill=hexc('ffd23f'))
    d.rectangle((16, 8, 48, 11), fill=hexc('c99a1c'))
    for x, c in ((22, 'ff3b5c'), (32, '5effd8'), (42, 'ff3b5c')):
        d.rectangle((x - 1, 8, x + 1, 10), fill=hexc(c))
    # bony hands + scepter
    hy = 44 - (8 if frame == 2 else 0)
    d.ellipse((4, hy, 12, hy + 8), fill=hexc('efe8d8'))
    d.ellipse((52, 44, 60, 52), fill=hexc('efe8d8'))
    d.line([(8, hy - 14), (8, hy + 14)], fill=hexc('c99a1c'), width=2)
    d.ellipse((4, hy - 20, 12, hy - 12), fill=glow)
    return add_outline(im)


def boss_will(frame):
    """Commander Will - alien commander in a saucer mech (World 4)."""
    im = Image.new('RGBA', (80, 64))
    d = ImageDraw.Draw(im)
    # dome
    d.ellipse((24, 2, 56, 34), fill=hexc('7ff3ff'))
    d.ellipse((28, 5, 40, 15), fill=hexc('dcfdff'))
    # alien
    d.ellipse((31, 10, 49, 30), fill=hexc('5ee07a'))
    ey = hexc('ff3355') if frame == 2 else K
    if frame == 3:
        d.line([(34, 17), (39, 22)], fill=K, width=2)
        d.line([(39, 17), (34, 22)], fill=K, width=2)
        d.line([(41, 17), (46, 22)], fill=K, width=2)
        d.line([(46, 17), (41, 22)], fill=K, width=2)
    else:
        d.ellipse((33, 15, 39, 22), fill=ey)
        d.ellipse((41, 15, 47, 22), fill=ey)
        d.point((35, 17), fill=hexc('ffffff'))
        d.point((43, 17), fill=hexc('ffffff'))
    d.line([(36, 26), (44, 26)], fill=K)
    d.line([(35, 10), (31, 4)], fill=hexc('2f9e55'))
    d.line([(45, 10), (49, 4)], fill=hexc('2f9e55'))
    # saucer
    d.ellipse((2, 26, 77, 50), fill=hexc('c8d0dc'))
    d.ellipse((2, 26, 77, 38), fill=hexc('e8eef5'))
    d.rectangle((2, 36, 77, 38), fill=hexc('8a94a6'))
    for i, x in enumerate(range(10, 72, 10)):
        lit = (i + frame) % 2 == 0
        d.ellipse((x - 2, 40, x + 2, 44), fill=hexc('ff9a2e') if lit else hexc('c4601a'))
    # cannons
    cy = 48 if frame != 2 else 50
    d.rectangle((14, cy, 22, cy + 10), fill=hexc('6c7689'))
    d.rectangle((58, cy, 66, cy + 10), fill=hexc('6c7689'))
    d.rectangle((15, cy + 9, 21, cy + 11), fill=hexc('ff3355') if frame == 2 else hexc('3a3a5c'))
    d.rectangle((59, cy + 9, 65, cy + 11), fill=hexc('ff3355') if frame == 2 else hexc('3a3a5c'))
    # beam emitter
    d.ellipse((32, 46, 48, 56), fill=hexc('4fa8ff') if frame != 3 else hexc('8a94a6'))
    return add_outline(im)


def boss_paradox(frame):
    """PARADOX, the Tense Breaker - a cracked crystal hourglass entity (final).
    12 frames: for each tense phase (blue, pink, orange, purple sand) an
    idle, an attack (red eye) and a hurt (X eye) frame."""
    phase, state = divmod(frame, 3)
    im = Image.new('RGBA', (64, 80))
    d = ImageDraw.Draw(im)
    body = hexc('2b1458')
    edge = hexc('b46cff')
    # hourglass body
    d.polygon([(10, 6), (54, 6), (36, 40), (54, 74), (10, 74), (28, 40)], fill=body)
    d.polygon([(10, 6), (54, 6), (36, 40), (54, 74), (10, 74), (28, 40)], outline=edge)
    d.rectangle((6, 2, 57, 7), fill=hexc('ffd23f'))
    d.rectangle((6, 72, 57, 77), fill=hexc('ffd23f'))
    # cracks
    crack = hexc('ff8ad8')
    d.line([(16, 10), (24, 20), (20, 28)], fill=crack)
    d.line([(46, 64), (40, 56), (44, 50)], fill=crack)
    # sand
    sand = [hexc('3f8cff'), hexc('ff2bd6'), hexc('ffb347'), hexc('b46cff')][phase]
    d.polygon([(20, 14), (44, 14), (34, 34), (30, 34)], fill=sand)
    d.polygon([(32, 44), (46, 70), (18, 70)], fill=shade(sand, 0.8))
    d.line([(32, 34), (32, 60)], fill=sand)
    # eye
    if state == 2:
        d.line([(26, 36), (38, 44)], fill=hexc('ffffff'), width=2)
        d.line([(38, 36), (26, 44)], fill=hexc('ffffff'), width=2)
    else:
        d.ellipse((24, 33, 40, 47), fill=hexc('ffffff'))
        pc = hexc('ff3355') if state == 1 else K
        d.ellipse((29, 36, 35, 44), fill=pc)
        d.rectangle((30, 37, 31, 38), fill=hexc('ffffff'))
    return add_outline(im)


def build_bosses():
    for name, fn in (('boss_routine', boss_routine), ('boss_glitch', boss_glitch), ('boss_king', boss_king),
                     ('boss_will', boss_will), ('boss_paradox', boss_paradox)):
        n = 12 if name == 'boss_paradox' else 4
        save(sheet([fn(i) for i in range(n)]), name)


# ------------------------------------------------------------------ icon
def build_icon():
    im = Image.new('RGBA', (32, 32))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, 31, 31), fill=hexc('2b1458'))
    d.ellipse((2, 2, 29, 29), fill=hexc('3f8cff'))
    d.ellipse((4, 4, 27, 27), fill=hexc('fdf6e3'))
    d.line([(16, 16), (16, 7)], fill=K, width=2)
    d.line([(16, 16), (22, 19)], fill=K, width=2)
    d.line([(5, 26), (26, 5)], fill=hexc('ff3b5c'), width=3)
    d.line([(6, 26), (26, 6)], fill=hexc('ffd23f'), width=1)
    im = add_outline(im)
    big = im.resize((256, 256), Image.NEAREST)
    big.save(os.path.join(ROOT, 'icon.png'))
    big.save(os.path.join(ROOT, 'icon.ico'), sizes=[(16, 16), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])


if __name__ == '__main__':
    build_items()
    build_projectiles()
    build_effects()
    build_ui()
    build_bosses()
    build_icon()
    print('objects ok')
