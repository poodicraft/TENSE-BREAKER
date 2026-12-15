"""Generates the art for Tempo's house and the TimeTalk group chat:
room tiles, furniture, the computer, friend avatars, the map house node
and the chat app icon. Everything is drawn at 1x and shown at 2x in the room.
"""
import os
from PIL import Image, ImageDraw
from pixel import hexc, shade, OUTLINE, from_ascii, sheet, add_outline
from gen_characters import HEAD, HEAD_BLINK, TORSO, player_palette

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'assets', 'home')
UI = os.path.join(ROOT, 'assets', 'ui')
os.makedirs(OUT, exist_ok=True)
K = OUTLINE


def save(img, name, folder=OUT):
    img.save(os.path.join(folder, name + '.png'))


def box(d, x0, y0, x1, y1, fill, light=None, dark=None, outline=True):
    if outline:
        d.rectangle((x0, y0, x1, y1), fill=K)
        x0, y0, x1, y1 = x0 + 1, y0 + 1, x1 - 1, y1 - 1
    d.rectangle((x0, y0, x1, y1), fill=fill)
    if light:
        d.line((x0, y0, x1, y0), fill=light)
    if dark:
        d.line((x0, y1, x1, y1), fill=dark)


# ------------------------------------------------------------------ room tiles
def build_tiles():
    # wallpaper 16x16: soft purple with a thin stripe and a tiny dot pattern
    w = Image.new('RGBA', (16, 16), hexc('4a3f7a'))
    d = ImageDraw.Draw(w)
    d.line((0, 0, 0, 15), fill=hexc('54488a'))
    d.line((8, 0, 8, 15), fill=hexc('433870'))
    d.point((4, 4), fill=hexc('5d5196'))
    d.point((12, 12), fill=hexc('5d5196'))
    save(w, 'wall')
    # wainscot 16x16 (lower wall panels)
    p = Image.new('RGBA', (16, 16), hexc('3a2f5e'))
    d = ImageDraw.Draw(p)
    d.line((0, 0, 15, 0), fill=hexc('6c5aa8'))
    d.line((0, 1, 15, 1), fill=hexc('2a2148'))
    d.rectangle((2, 4, 13, 13), outline=hexc('2e2550'))
    d.line((3, 5, 12, 5), fill=hexc('44386e'))
    save(p, 'wainscot')
    # floor planks 32x16
    f = Image.new('RGBA', (32, 16), hexc('9a6038'))
    d = ImageDraw.Draw(f)
    for y in (0, 8):
        d.line((0, y, 31, y), fill=hexc('6b3f22'))
        d.line((0, y + 1, 31, y + 1), fill=hexc('b07444'))
    d.line((10, 1, 10, 7), fill=hexc('6b3f22'))
    d.line((26, 9, 26, 15), fill=hexc('6b3f22'))
    d.point((4, 4), fill=hexc('84502c'))
    d.point((19, 12), fill=hexc('84502c'))
    save(f, 'floor')


# ------------------------------------------------------------------ furniture
def build_furniture():
    # door 22x42, two frames: closed, open
    frames = []
    for opened in (False, True):
        im = Image.new('RGBA', (22, 42))
        d = ImageDraw.Draw(im)
        box(d, 0, 0, 21, 41, hexc('5a3420'))           # frame
        if opened:
            d.rectangle((2, 2, 19, 41), fill=hexc('140f22'))
            d.rectangle((2, 2, 6, 41), fill=hexc('b07a45'))   # door edge seen open
            d.line((6, 2, 6, 41), fill=hexc('7a4c28'))
            d.rectangle((8, 30, 19, 41), fill=hexc('2a2440'))  # light from hallway
        else:
            d.rectangle((2, 2, 19, 41), fill=hexc('b07a45'))
            d.rectangle((5, 5, 16, 18), outline=hexc('8a5a30'))
            d.rectangle((5, 22, 16, 37), outline=hexc('8a5a30'))
            d.line((3, 2, 3, 41), fill=hexc('c8925a'))
            d.rectangle((15, 21, 17, 23), fill=hexc('ffd23f'))
            d.point((15, 21), fill=hexc('fff7c2'))
        frames.append(im)
    save(sheet(frames), 'door')

    # window 46x36: white frame, glass is transparent so the world shows behind it
    win = Image.new('RGBA', (46, 36))
    d = ImageDraw.Draw(win)
    d.rectangle((0, 0, 45, 35), fill=K)
    d.rectangle((1, 1, 44, 34), fill=hexc('e8e0d0'))
    d.rectangle((4, 4, 41, 29), fill=(0, 0, 0, 0))
    d.rectangle((22, 4, 23, 29), fill=hexc('e8e0d0'))
    d.rectangle((4, 16, 41, 17), fill=hexc('e8e0d0'))
    d.line((4, 4, 41, 4), fill=hexc('b8b0a0'))
    d.rectangle((0, 30, 45, 35), fill=K)
    d.rectangle((1, 31, 44, 34), fill=hexc('f4ecdc'))       # sill
    d.line((1, 34, 44, 34), fill=hexc('b8b0a0'))
    # a soft glass glint
    for i in range(5):
        d.point((8 + i, 12 - i), fill=(255, 255, 255, 70))
        d.point((28 + i, 26 - i), fill=(255, 255, 255, 50))
    save(win, 'window')
    # curtains 12x40 (drawn on both sides, flipped in code)
    cur = Image.new('RGBA', (12, 40))
    d = ImageDraw.Draw(cur)
    d.rectangle((0, 0, 11, 1), fill=hexc('6b4a2e'))
    d.polygon([(0, 2), (11, 2), (8, 38), (0, 39)], fill=K)
    d.polygon([(1, 2), (10, 2), (7, 37), (1, 38)], fill=hexc('ff6f91'))
    for x in (3, 6):
        d.line((x, 3, x - 1 if x == 3 else x - 2, 36), fill=hexc('d94b70'))
    d.line((1, 3, 1, 37), fill=hexc('ff9ab4'))
    save(cur, 'curtain')

    # desk 60x26
    im = Image.new('RGBA', (60, 26))
    d = ImageDraw.Draw(im)
    box(d, 0, 0, 59, 4, hexc('a8703f'), hexc('c88a52'), hexc('7a4c28'))
    box(d, 2, 4, 6, 25, hexc('8a5a30'))
    box(d, 36, 4, 57, 25, hexc('8a5a30'))
    for y in (7, 15):
        box(d, 38, y, 55, y + 6, hexc('a8703f'), hexc('c88a52'))
        d.rectangle((45, y + 3, 48, y + 3), fill=hexc('ffd23f'))
    save(im, 'desk')

    # monitor 30x24, two frames: off / on (tiny chat app on screen)
    frames = []
    for on in (False, True):
        im = Image.new('RGBA', (30, 24))
        d = ImageDraw.Draw(im)
        d.rectangle((0, 0, 29, 18), fill=K)
        d.rectangle((1, 1, 28, 17), fill=hexc('2a2840'))
        if on:
            d.rectangle((2, 2, 27, 16), fill=hexc('27244a'))
            d.rectangle((2, 2, 4, 16), fill=hexc('16142b'))
            d.rectangle((5, 2, 10, 16), fill=hexc('1f1c3b'))
            for i, y in enumerate((4, 7, 10, 13)):
                d.point((12, y), fill=hexc(['ff6fd8', '5effa0', 'ffb347', '7fd4ff'][i]))
                d.line((14, y, 14 + (9 - i * 2) + (i % 2) * 4, y), fill=hexc('b7b0e0'))
            d.point((3, 4), fill=hexc('ffd23f'))
            d.point((3, 7), fill=hexc('7c6cff'))
        else:
            d.rectangle((2, 2, 27, 16), fill=hexc('15132a'))
            d.line((4, 4, 9, 4), fill=hexc('2c2a48'))
        d.rectangle((12, 18, 17, 21), fill=K)
        d.rectangle((13, 18, 16, 20), fill=hexc('4a4868'))
        d.rectangle((8, 21, 21, 23), fill=K)
        d.rectangle((9, 21, 20, 22), fill=hexc('4a4868'))
        frames.append(im)
    save(sheet(frames), 'monitor')

    # keyboard 22x4 and mouse 4x4
    kb = Image.new('RGBA', (22, 4))
    d = ImageDraw.Draw(kb)
    d.rectangle((0, 0, 21, 3), fill=K)
    d.rectangle((1, 1, 20, 2), fill=hexc('6c6a8a'))
    for x in range(2, 20, 2):
        d.point((x, 1), fill=hexc('a9a3d1'))
    save(kb, 'keyboard')

    # PC tower 14x28 with a rainbow light strip
    im = Image.new('RGBA', (14, 28))
    d = ImageDraw.Draw(im)
    box(d, 0, 0, 13, 27, hexc('2a2840'), hexc('4a4868'))
    for i, c in enumerate(['ff3b5c', 'ffb347', 'ffd23f', '5effa0', '7fd4ff', 'b46cff']):
        d.rectangle((3, 4 + i * 3, 3, 5 + i * 3), fill=hexc(c))
    d.rectangle((6, 4, 10, 8), fill=hexc('1a1830'))
    d.ellipse((6, 13, 10, 17), fill=hexc('4a4868'))
    d.point((9, 24), fill=hexc('5effa0'))
    save(im, 'tower')

    # gaming chair 20x32 (side view, facing right)
    im = Image.new('RGBA', (20, 32))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 0, 7, 19), fill=K)
    d.rectangle((2, 1, 6, 18), fill=hexc('d93a4e'))
    d.line((3, 2, 3, 17), fill=hexc('ff6f7f'))
    d.rectangle((4, 4, 5, 12), fill=hexc('1a1423'))
    d.rectangle((1, 17, 18, 21), fill=K)
    d.rectangle((2, 18, 17, 20), fill=hexc('d93a4e'))
    d.line((2, 18, 17, 18), fill=hexc('ff6f7f'))
    d.rectangle((9, 21, 10, 27), fill=K)
    d.rectangle((3, 27, 16, 28), fill=K)
    for x in (3, 9, 15):
        d.rectangle((x, 29, x + 1, 31), fill=K)
    save(im, 'chair')

    # bed 64x26
    im = Image.new('RGBA', (64, 26))
    d = ImageDraw.Draw(im)
    box(d, 0, 0, 5, 25, hexc('8a5a30'), hexc('a8703f'))       # headboard
    box(d, 58, 8, 63, 25, hexc('8a5a30'), hexc('a8703f'))     # footboard
    box(d, 4, 12, 59, 21, hexc('f4ecdc'))                      # mattress
    box(d, 6, 7, 18, 13, hexc('ffffff'), None, hexc('d8d0c0'))  # pillow
    box(d, 16, 10, 59, 19, hexc('5a8cff'), hexc('8ab0ff'), hexc('3a64c8'))  # blanket
    for x in range(22, 58, 8):
        d.line((x, 12, x + 3, 17), fill=hexc('7aa4ff'))
    d.rectangle((6, 21, 57, 23), fill=K)
    d.rectangle((6, 23, 9, 25), fill=K)
    d.rectangle((54, 23, 57, 25), fill=K)
    save(im, 'bed')

    # bookshelf 38x28
    im = Image.new('RGBA', (38, 28))
    d = ImageDraw.Draw(im)
    box(d, 0, 0, 37, 27, hexc('8a5a30'), hexc('a8703f'))
    d.rectangle((2, 2, 35, 12), fill=hexc('3a2418'))
    d.rectangle((2, 15, 35, 25), fill=hexc('3a2418'))
    d.rectangle((1, 13, 36, 14), fill=hexc('a8703f'))
    cols = ['ff3b5c', 'ffd23f', '5effa0', '7fd4ff', 'b46cff', 'ffb347', 'ff6fd8', 'f4ecdc']
    x = 3
    for i in range(9):
        h = 7 + (i * 3) % 4
        d.rectangle((x, 12 - h, x + 2, 12), fill=hexc(cols[i % len(cols)]))
        x += 4 if i % 3 else 3
    x = 3
    for i in range(6):
        h = 6 + (i * 5) % 4
        d.rectangle((x, 25 - h, x + 3, 25), fill=hexc(cols[(i + 3) % len(cols)]))
        x += 5
    d.ellipse((30, 18, 34, 22), fill=hexc('ffd23f'))            # tiny trophy ball
    d.rectangle((31, 22, 33, 25), fill=hexc('c99a1c'))
    save(im, 'shelf')

    # poster 22x30: a Time Shard on a night sky
    im = Image.new('RGBA', (22, 30))
    d = ImageDraw.Draw(im)
    box(d, 0, 0, 21, 29, hexc('1b1838'))
    for (px, py) in ((4, 4), (17, 6), (6, 22), (16, 24), (11, 3)):
        d.point((px, py), fill=hexc('fff7c2'))
    shard = Image.open(os.path.join(ROOT, 'assets', 'sprites', 'shard.png')).crop((0, 0, 16, 16))
    im.paste(shard, (3, 7), shard)
    d.rectangle((3, 24, 18, 26), fill=hexc('ffd23f'))
    d.line((5, 25, 16, 25), fill=hexc('c99a1c'))
    save(im, 'poster')

    # wall clock 14x14 (a Time Keeper needs one)
    im = Image.new('RGBA', (14, 14))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, 13, 13), fill=K)
    d.ellipse((1, 1, 12, 12), fill=hexc('ffd23f'))
    d.ellipse((2, 2, 11, 11), fill=hexc('fdf6e3'))
    d.line((7, 7, 7, 3), fill=K)
    d.line((7, 7, 10, 7), fill=K)
    save(im, 'clock')

    # plant 14x22
    im = Image.new('RGBA', (14, 22))
    d = ImageDraw.Draw(im)
    for (x0, y0, x1, y1) in ((2, 2, 7, 10), (6, 0, 11, 9), (0, 7, 6, 13), (7, 6, 13, 12)):
        d.ellipse((x0, y0, x1, y1), fill=K)
    for (x0, y0, x1, y1) in ((3, 3, 6, 9), (7, 1, 10, 8), (1, 8, 5, 12), (8, 7, 12, 11)):
        d.ellipse((x0, y0, x1, y1), fill=hexc('3fbf6a'))
    d.point((8, 3), fill=hexc('7fe89a'))
    box(d, 3, 12, 10, 21, hexc('d9693a'), hexc('f08a5a'), hexc('a8462a'))
    save(im, 'plant')

    # floor lamp 12x38 and its glow
    im = Image.new('RGBA', (12, 38))
    d = ImageDraw.Draw(im)
    d.polygon([(2, 0), (9, 0), (11, 8), (0, 8)], fill=K)
    d.polygon([(3, 1), (8, 1), (10, 7), (1, 7)], fill=hexc('ffe9a0'))
    d.rectangle((5, 8, 6, 34), fill=K)
    d.rectangle((2, 34, 9, 37), fill=K)
    d.rectangle((3, 35, 8, 36), fill=hexc('4a4868'))
    save(im, 'lamp')

    # rug 90x8
    im = Image.new('RGBA', (90, 8))
    d = ImageDraw.Draw(im)
    d.ellipse((0, 0, 89, 7), fill=hexc('2a1f4a'))
    d.ellipse((2, 1, 87, 6), fill=hexc('7c6cff'))
    d.ellipse((12, 2, 77, 5), fill=hexc('b46cff'))
    save(im, 'rug')


# ------------------------------------------------------------------ avatars
FRIENDS = {
    # name: hair, cloth, light, dark, accessory, pants, skin, skin_shadow
    'mia': ('9b5de5', 'ff6fd8', 'ff9ae6', 'c13fa8', 'fff7c2', '3a3a5a', 'f1c27d', 'c99a5a'),
    'leo': ('5a3420', '3fbf6a', '7fe89a', '2a8a4a', '3fbf6a', '2a2840', 'c68642', '9a5e2c'),
    'zoe': ('ff8a2e', 'ffd23f', 'fff099', 'c99a1c', 'ff3b5c', '2a2840', 'ffdbac', 'e0a878'),
    'max': ('1a1423', '3f8cff', '7fb8ff', '2a5cc8', 'ff8a2e', '2a2840', '8d5524', '5e3818'),
}


def avatar_from(pal, blink=False):
    rows = (HEAD_BLINK if blink else HEAD) + TORSO['down'][:5]
    im = from_ascii(rows, pal)
    out = Image.new('RGBA', (16, 16))
    out.paste(im, (0, 0), im)
    return out


def build_avatars():
    base = player_palette('tempo')
    for name, (hair, cloth, light, dark, acc, pants, skin, skin_d) in FRIENDS.items():
        pal = dict(base)
        pal['H'] = hexc(hair)
        pal['h'] = shade(hexc(hair), 0.72)
        pal['Y'] = hexc(acc)
        pal['C'] = hexc(cloth)
        pal['L'] = hexc(light)
        pal['c'] = hexc(dark)
        pal['S'] = hexc(skin)
        pal['s'] = hexc(skin_d)
        if name == 'max':          # Max wears glasses
            pal['G'] = hexc('ffffff')
            pal['g'] = hexc('7fd4ff')
        if name == 'leo':          # Leo's green cap band
            pal['G'] = hexc('ffffff')
        save(avatar_from(pal), 'avatar_' + name)
    # GrammarBot: a friendly robot face
    bot = from_ascii([
        ".......KK.......", ".......KYK......", "......KKKK......", "...KKKKKKKKKK...",
        "..KMMMMMMMMMMK..", ".KMMWWWMMWWWMMK.", ".KMWKKWMMWKKWMK.", ".KMWKKWMMWKKWMK.",
        ".KMMWWWMMWWWMMK.", "KKMMMMMMMMMMMMKK", "KMKMMGGGGGGMMKMK", "KKKMMMMMMMMMMKKK",
        "..KMMMMMMMMMMK..", "...KKKKKKKKKK...", "....KCCCCCCK....", "...KCCCCCCCCK...",
    ], {'K': K, 'Y': hexc('ffd23f'), 'M': hexc('a7b1bf'), 'W': hexc('ffffff'), 'G': hexc('5effa0'),
        'C': hexc('7c6cff')})
    save(bot, 'avatar_bot')


# ------------------------------------------------------------------ UI pieces
def build_ui():
    # map node: a little house, 16x16
    house = from_ascii([
        "................", ".......KK..KK...", "......KRRK.KK...", ".....KRRRRKKK...",
        "....KRRRRRRKK...", "...KRRRRRRRRK...", "..KRRRRRRRRRRK..", ".KKKKKKKKKKKKKK.",
        "..KWWWWWWWWWWK..", "..KWKKKWWKKKWK..", "..KWKBKWWKDKWK..", "..KWKKKWWKDKWK..",
        "..KWWWWWWKDYWK..", "..KWWWWWWKDKWK..", "..KKKKKKKKKKKK..", "................"],
        {'K': K, 'R': hexc('ff5d73'), 'W': hexc('fdf6e3'), 'B': hexc('7fd4ff'), 'Y': hexc('ffd23f'),
         'D': hexc('b07a45')})
    save(house, 'node_home', UI)
    # TimeTalk app icon 16x16: speech bubble with an hourglass
    icon = from_ascii([
        "................", "..KKKKKKKKKKKK..", ".KPPPPPPPPPPPPK.", "KPPPKKKKKKKPPPPK",
        "KPPPKYYYYYKPPPPK", "KPPPPKWWWKPPPPPK", "KPPPPPKWKPPPPPPK", "KPPPPPKWKPPPPPPK",
        "KPPPPKWYWKPPPPPK", "KPPPKYYYYYKPPPPK", "KPPPKKKKKKKPPPPK", ".KPPPPPPPPPPPPK.",
        "..KKKKPPKKKKKK..", "....KPPK........", "....KPK.........", "....KK.........."],
        {'K': K, 'P': hexc('7c6cff'), 'Y': hexc('ffd23f'), 'W': hexc('fff7c2')})
    save(icon, 'app_icon')
    # chat bubble icon for the HUD / prompts, 16x16 with a "3" style dot
    ping = Image.new('RGBA', (10, 10))
    d = ImageDraw.Draw(ping)
    d.ellipse((0, 0, 9, 9), fill=K)
    d.ellipse((1, 1, 8, 8), fill=hexc('ff3b5c'))
    save(ping, 'badge')


if __name__ == '__main__':
    build_tiles()
    build_furniture()
    build_avatars()
    build_ui()
    print('home art ok')
