"""Generates the player (all skins) and every regular enemy sprite sheet."""
import os
from pixel import from_ascii, override, sheet, hexc, OUTLINE, shift
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'assets', 'sprites')
os.makedirs(OUT, exist_ok=True)

# ---------------------------------------------------------------- PLAYER
# Tempo, the apprentice Time Keeper. 16x20 frames, facing right.
HEAD = [
    "....KKKKKKK.....",
    "..KKHHHHHHHKK...",
    ".KHHHHHHHHHHHK..",
    "KHHhHHHHHHHHHHK.",
    "KHhYYYYYYYYYYYK.",
    "KHYGgYYYYYGgYYK.",
    "KHhYYSSSSSSYYK..",
    "KHhSSSSSKWSSKWK.",
    ".KhSSSSSKKSSKKK.",
    "..KSSSSSSSSsSK..",
    "...KKsSSSSSKK...",
]
HEAD_BLINK = override(HEAD, {7: "KHhSSSSSSSSSSSK.", 8: ".KhSSSSSKKSSKKK."})

TORSO = {
    'down': [
        "...KKCCCCCCK....",
        "..KCCLCCCYCCK...",
        "..KCLCCCYYCCK...",
        "..KCKCCCCCCCK...",
        "..KSKccccccSK...",
        "...KKPPPPPPK....",
    ],
    'swingA': [  # front arm forward, back arm back
        "...KKCCCCCCK....",
        "..KCCLCCCYCCKK..",
        ".KCCLCCCYYCCCSK.",
        ".KSKCCCCCCCKKK..",
        "..KKKccccccK....",
        "...KKPPPPPPK....",
    ],
    'swingB': [
        "...KKCCCCCCK....",
        ".KKCCLCCCYCCK...",
        "KSCCLCCCYYCCK...",
        ".KKKCCCCCCKCK...",
        "...KccccccKSK...",
        "...KKPPPPPPK....",
    ],
    'up': [  # arms raised (jump)
        ".KK.KCCCCCK.KK..",
        ".KSKCLCCCYCKSK..",
        "..KCLCCCYYCCK...",
        "..KCCCCCCCCCK...",
        "...KccccccccK...",
        "...KKPPPPPPK....",
    ],
}

LEGS = {
    'idle': [
        "...KPPpKPPpK....",
        "...KPPKKPPKK....",
        "...KBBBKKBBBK...",
        "...KKKKKKKKKK...",
    ],
    'run0': [
        "..KPPpK.KPPpK...",
        ".KPPK....KPPK...",
        ".KBBBK...KBBBK..",
        ".KKKK.....KKKK..",
    ],
    'run1': [
        "....KPPpPPK.....",
        "....KPPKPPK.....",
        "...KBBBKBBBK....",
        "...KKKKKKKKK....",
    ],
    'run2': [
        "...KPPpKPPpK....",
        "..KBBKK.KPPK....",
        "..KKK...KBBBK...",
        "........KKKK....",
    ],
    'run3': [
        "....KPPpPPK.....",
        "...KPPKKBBBK....",
        "..KBBBK.KKKK....",
        "..KKKK..........",
    ],
    'jump': [
        "...KPPpKPPpK....",
        "...KPPK.KBBBK...",
        "..KBBBK.KKKK....",
        "..KKKK..........",
    ],
    'fall': [
        "..KPPpK.KPPpK...",
        "..KPPK...KPPK...",
        "..KBBK...KBBK...",
        "..KKKK...KKKK...",
    ],
}

SKINS = {
    # name: hair, hoodie, hoodie light, hoodie shadow, accent, pants
    'tempo':     ('5a3a29', '3f8cff', '8cc4ff', '2557b8', 'ffd23f', '33405e'),
    'crimson':   ('2b1a17', 'e3413b', 'ff8f7a', '9c2028', 'ffe08a', '3b2a33'),
    'forest':    ('c47b2c', '3fae55', '93e08c', '23733a', 'f9f1a5', '4a3b2a'),
    'neon':      ('ff4fd8', '1e1e2e', '3a3a5c', '0e0e18', '2ef2ff', '2a2a40'),
    'royal':     ('f2d16b', '7b3fe4', 'b493ff', '4c1f9e', 'ffd23f', 'ffffff'),
    'astronaut': ('fafafa', 'e8eef5', 'ffffff', 'a7b4c6', 'ff8a2e', '6f7f99'),
    'shadow':    ('101018', '262636', '44445c', '12121c', 'ff3355', '1a1a26'),
}


def player_palette(skin):
    hair, cloth, light, dark, acc, pants = SKINS[skin]
    H = hexc(hair)
    return {
        'K': OUTLINE,
        'H': H,
        'h': tuple(int(v * 0.72) for v in H[:3]) + (255,),
        'Y': hexc(acc),
        'G': hexc('7ff3ff'),
        'g': hexc('2ab0d8'),
        'S': hexc('ffcf9e'),
        's': hexc('e0a070'),
        'W': hexc('ffffff'),
        'C': hexc(cloth),
        'L': hexc(light),
        'c': hexc(dark),
        'P': hexc(pants),
        'p': tuple(int(v * 0.7) for v in hexc(pants)[:3]) + (255,),
        'B': hexc('f4f4f4') if skin != 'shadow' else hexc('ff3355'),
    }


def compose(head, torso, legs, head_dy=0, torso_dy=0):
    pal_rows = ['.' * 16] * 20
    img_rows = [list(r) for r in pal_rows]

    def put(rows, oy):
        for y, r in enumerate(rows):
            yy = y + oy
            if 0 <= yy < 20:
                for x, ch in enumerate(r):
                    if ch != '.':
                        img_rows[yy][x] = ch
    if torso_dy < 0:
        # body bobs up on passing frames: stretch the legs so they stay
        # attached to the hoodie instead of leaving an empty row
        legs = [legs[0]] * (-torso_dy) + list(legs)
        put(legs, 16 + torso_dy)
    else:
        put(legs, 16)
    put(torso, 10 + torso_dy)
    put(head, 0 + head_dy)
    return [''.join(r) for r in img_rows]


def player_frames():
    # order: idle0 idle1 blink run0..3 jump fall hurt victory
    f = []
    f.append(compose(HEAD, TORSO['down'], LEGS['idle']))
    f.append(compose(HEAD, TORSO['down'], LEGS['idle'], head_dy=1, torso_dy=1))
    f.append(compose(HEAD_BLINK, TORSO['down'], LEGS['idle']))
    # run cycle: body dips 1px on the wide strides and stands tall on the
    # passing frames (never raised above row 0, so the hair isn't clipped)
    f.append(compose(HEAD, TORSO['swingA'], LEGS['run0'], head_dy=1, torso_dy=1))
    f.append(compose(HEAD, TORSO['down'], LEGS['run1']))
    f.append(compose(HEAD, TORSO['swingB'], LEGS['run2'], head_dy=1, torso_dy=1))
    f.append(compose(HEAD, TORSO['down'], LEGS['run3']))
    f.append(compose(HEAD, TORSO['up'], LEGS['jump']))
    f.append(compose(HEAD, TORSO['swingB'], LEGS['fall']))
    hurt_head = override(HEAD, {7: "KHhSSSSSKKSSKKK.", 8: ".KhSSSSSSSSSSKK.", 9: "..KSSSSSSKKsSK.."})
    f.append(compose(hurt_head, TORSO['up'], LEGS['fall']))
    f.append(compose(HEAD_BLINK, TORSO['up'], LEGS['idle']))
    return f


def build_player():
    frames = player_frames()
    for skin in SKINS:
        pal = player_palette(skin)
        imgs = [from_ascii(fr, pal) for fr in frames]
        sheet(imgs).save(os.path.join(OUT, f'player_{skin}.png'))
    # small portrait icons for the shop (head only, scaled later by the UI)


# ---------------------------------------------------------------- ENEMIES
E = {}

# World 1 - THE DAILY WORLD ------------------------------------------------
E['w1_walker'] = dict(
    pal={'K': OUTLINE, 'Y': hexc('ffd23f'), 'y': hexc('c99a1c'), 'R': hexc('ef4b45'), 'r': hexc('a8282c'),
         'W': hexc('fdf6e3'), 'w': hexc('d8cfb8'), 'B': hexc('3b3b4f')},
    a=[
        "..KKK......KKK..",
        ".KYYyK....KYYyK.",
        ".KYyyKKKKKKyyyK.",
        "..KKKRRRRRRKKK..",
        "...KRRRRRRRrK...",
        "..KRRWWWWWWrrK..",
        ".KRWKKWWWWKKwrK.",
        ".KRWWKKWWKKWwrK.",
        ".KRWWKWWWWKWwrK.",
        ".KRWWWWKWWWWwrK.",
        ".KRWWWKKKKWWwrK.",
        "..KrWWKWWKWwrK..",
        "...KrrrrrrrrK...",
        "....KKKKKKKK....",
        "....KBK..KBK....",
        "...KBBK..KBBK...",
    ],
    b={0: "...KKK....KKK...", 1: "..KYYyK..KYYyK..", 2: "..KYyyKKKKyyyK..",
       14: "...KBK....KBK...", 15: "..KBBK....KBBK.."},
)

E['w1_flyer'] = dict(
    pal={'K': OUTLINE, 'G': hexc('a9b3c6'), 'g': hexc('6f7a91'), 'P': hexc('8f6fc8'), 'O': hexc('ff9a2e'),
         'W': hexc('ffffff'), 'w': hexc('dfe5ee')},
    a=[
        "................",
        "..KKK...........",
        ".KgggK.....KKK..",
        ".KggggK...KGGGK.",
        "..KggggK.KGGWKK.",
        "...KgggKKGGGGKOO",
        ".KKKKgGGGGGGGKO.",
        "KGGGGGGGGGGGGK..",
        ".KPPGGwGGGGGK...",
        "..KPPPwwGGGK....",
        "...KKPPPPPK.....",
        ".....KKKKK......",
        "......O.O.......",
        "................",
        "................",
        "................",
    ],
    b={1: "................", 2: "...........KKK..", 3: "..........KGGGK.", 4: ".........KGGWKK.",
       5: "....KKKKKGGGGKOO", 6: ".KKKGGGGGGGGGKO.", 7: "KGGGgggggGGGGK..", 8: ".KPPKggggKGGK...",
       9: "..KPPKgggKGK....", 10: "...KKPKggKK....."},
)

E['w1_jumper'] = dict(
    pal={'K': OUTLINE, 'W': hexc('ffffff'), 'w': hexc('c9d2de'), 'R': hexc('ff4d6d')},
    a=[
        "................",
        "................",
        ".....KKKKKK.....",
        "...KKWWKKWWKK...",
        "..KWWWKKKKWWwK..",
        "..KWWWWKKWWWwK..",
        ".KWKWWWWWWWWKwK.",
        ".KKKKWKWWKWKKKK.",
        ".KKWWRKWWKRWWKK.",
        ".KWWWWWWWWWWWwK.",
        ".KWWKKWWWWKKWwK.",
        "..KWKKKKKKKKwK..",
        "..KWWKWWWWKwwK..",
        "...KKwwwwwwKK...",
        ".....KKKKKK.....",
        "................",
    ],
    b={},
)

E['w1_guardian'] = dict(
    pal={'K': OUTLINE, 'B': hexc('3f8cff'), 'b': hexc('2557b8'), 'W': hexc('fdf6e3'), 'R': hexc('e3413b'),
         'r': hexc('9c2028'), 'G': hexc('3fae55'), 'g': hexc('23733a'), 'Y': hexc('ffd23f')},
    a=[
        "...KKKKKKKKKK...",
        "..KBBBBBBBBBbK..",
        "..KbWWWWWWWWbK..",
        ".KKKKKKKKKKKKKK.",
        ".KRRRRRRRRRRRrK.",
        ".KRWWKRRRRWWKrK.",
        ".KRKWWKRRKWWKrK.",
        ".KrWWWWWWWWWWrK.",
        "KKKKKKKKKKKKKKKK",
        "KGGGGGGGGGGGGGgK",
        "KGGKKKKKKKKKKGgK",
        "KgWKWKWKWKWKWWgK",
        "KKKKKKKKKKKKKKKK",
        "..KYK......KYK..",
        ".KYYK......KYYK.",
        ".KKKK......KKKK.",
    ],
    b={},
)

# World 2 - THE NOW ZONE ----------------------------------------------------
E['w2_walker'] = dict(
    pal={'K': OUTLINE, 'M': hexc('5b6488'), 'm': hexc('393f5c'), 'C': hexc('2ef2ff'), 'P': hexc('ff2bd6'),
         'L': hexc('8b95bd')},
    a=[
        "......KK........",
        "......KCK.......",
        "......KK........",
        "...KKKKKKKKKK...",
        "..KLLLLLLLLLMK..",
        "..KLKKKKKKKKMK..",
        "..KMKCCKKCCKmK..",
        "..KMKKKKKKKKmK..",
        "..KMMMMMMMMMmK..",
        "..KmmmmmmmmmmK..",
        "...KKKKKKKKKK...",
        "....KmPPPPmK....",
        "....KmmmmmmK....",
        "....KKKKKKKK....",
        "....KCK..KCK....",
        "...KKKK..KKKK...",
    ],
    b={6: "..KMKKCCKKCCmK..", 14: "...KCK....KCK...", 15: "..KKKK....KKKK.."},
)

E['w2_flyer'] = dict(
    pal={'K': OUTLINE, 'M': hexc('5b6488'), 'm': hexc('393f5c'), 'R': hexc('ff3355'), 'W': hexc('ffffff'),
         'C': hexc('2ef2ff'), 'L': hexc('8b95bd')},
    a=[
        "................",
        "KKKKKK....KKKKKK",
        "...KK......KK...",
        "...KKK....KKK...",
        "....KKKKKKKK....",
        "...KLLLLLLLMK...",
        "..KLMKKKKKKMmK..",
        "..KMKRRRRRRKmK..",
        "..KMKRRWWRRKmK..",
        "..KMKRRRRRRKmK..",
        "..KmMKKKKKKmmK..",
        "...KmmmmmmmmK...",
        "....KKKKKKKK....",
        ".....KC..CK.....",
        ".....C....C.....",
        "................",
    ],
    b={1: "..KKKKKKKKKKKK..", 2: "...KK......KK...", 13: ".....KCCCCK.....", 14: "......CCCC......"},
)

E['w2_shooter'] = dict(
    pal={'K': OUTLINE, 'M': hexc('5b6488'), 'm': hexc('393f5c'), 'P': hexc('ff2bd6'), 'W': hexc('ffffff'),
         'C': hexc('2ef2ff'), 'L': hexc('8b95bd')},
    a=[
        "................",
        "................",
        "................",
        "................",
        "....KKKKKK......",
        "...KLLLLLMK.....",
        "..KLMKKKKMmKKKKK",
        "..KMKPPPPKmMMMmK",
        "..KMKPWPPKmMMMCK",
        "..KMmKKKKmmKKKKK",
        "...KmmmmmmK.....",
        "....KKKKKK......",
        "....KmmmmK......",
        "...KMMMMMmK.....",
        "..KMMMMMMMmK....",
        "..KKKKKKKKKK....",
    ],
    b={8: "..KMKPWPPKmMMMWC", 7: "..KMKPPPPKmMMMmC", 9: "..KMmKKKKmmKKKKC"},
)

E['w2_guardian'] = dict(
    pal={'K': OUTLINE, 'M': hexc('5b6488'), 'm': hexc('393f5c'), 'P': hexc('ff2bd6'), 'p': hexc('a01c8c'),
         'C': hexc('2ef2ff'), 'c': hexc('1a9fb0'), 'L': hexc('8b95bd'), 'W': hexc('ffffff')},
    a=[
        "....KK....KK....",
        "...KCK....KCK...",
        "..KKKKKKKKKKKK..",
        ".KLLLLLLLLLLLMK.",
        ".KLKKKKKKKKKKmK.",
        ".KMKCCCKKCCCKmK.",
        ".KMKKKKKKKKKKmK.",
        ".KMMMMMMMMMMMmK.",
        "KPPPPPPPPPPPPPpK",
        "KPpKKKKKKKKKKppK",
        "KPpKCCCCCCCCKppK",
        "KPpKKKKKKKKKKppK",
        "KppppppppppppppK",
        ".KKmK......KmKK.",
        ".KMMK......KMMK.",
        ".KKKK......KKKK.",
    ],
    b={5: ".KMKKCCKKKCCKmK.", 10: "KPpKCWCCCCWCKppK"},
)

# World 3 - THE LOST KINGDOM ------------------------------------------------
E['w3_walker'] = dict(
    pal={'K': OUTLINE, 'W': hexc('efe8d8'), 'w': hexc('b8ad96'), 'R': hexc('ff6a3d'), 'S': hexc('9aa3ad')},
    a=[
        ".....KKKKK......",
        "....KWWWWwK.....",
        "...KWWWWWWwK....",
        "...KWKKWKKwK....",
        "...KWRKWRKwK....",
        "...KWWWKWWwK....",
        "....KWKWKwK.....",
        ".....KKKKK...K..",
        "....KKWWWKK.KSK.",
        "...KWKWWWKWKKSK.",
        "...KWKKwKKWWKSK.",
        "....KKWWwKK.KK..",
        ".....KWKwK......",
        ".....KWKwK......",
        "....KWK.KwK.....",
        "....KKK.KKK.....",
    ],
    b={12: ".....KWKwK......", 13: "....KWK.KwK.....", 14: "...KWK...KwK....", 15: "...KKK...KKK...."},
)

E['w3_flyer'] = dict(
    pal={'K': OUTLINE, 'P': hexc('6a3f8f'), 'p': hexc('42245e'), 'R': hexc('ff3b3b'), 'W': hexc('ffffff')},
    a=[
        "................",
        ".K............K.",
        ".KK..........KK.",
        ".KpK...KK...KpK.",
        ".KppK.KPPK.KppK.",
        ".KpppKPPPPKpppK.",
        ".KppKPRPPRPKppK.",
        "..KpKPPPPPPKpK..",
        "..KpKPWKKWPKpK..",
        "...KKKPPPPKKK...",
        "......KPPK......",
        ".......KK.......",
        "................",
        "................",
        "................",
        "................",
    ],
    b={1: "................", 2: "................", 3: ".......KK.......", 4: "......KPPK......",
       5: ".....KPPPPK.....", 6: ".KKKKPRPPRPKKKK.", 7: "KpppKPPPPPPKpppK", 8: "KppKKPWKKWPKKppK",
       9: ".KK..KPPPPK..KK.", 10: "......KPPK......"},
)

E['w3_shooter'] = dict(
    pal={'K': OUTLINE, 'S': hexc('8c8478'), 's': hexc('5e574d'), 'L': hexc('b3ab9d'), 'R': hexc('ff6a3d'),
         'Y': hexc('ffd23f')},
    a=[
        "................",
        "..K.........K...",
        ".KSK.......KSK..",
        ".KSSKKKKKKKSSK..",
        "..KSLLLLLLLSK...",
        "..KLKKSSSKKsK...",
        "..KLKRSSSKRsK...",
        "..KSSSSSSSSsK...",
        "..KSKKKKKKKsKK..",
        "..KSKRYRYRKssK..",
        "..KSKKKKKKKsK...",
        "...KSSSSSSsK....",
        "...KKKKKKKKK....",
        "..KLLLLLLLLsK...",
        "..KSSSSSSSSsK...",
        "..KKKKKKKKKKK...",
    ],
    b={9: "..KSKYRYRYKssK..", 6: "..KLKYSSSKYsK..."},
)

E['w3_guardian'] = dict(
    pal={'K': OUTLINE, 'S': hexc('aab4c2'), 's': hexc('6d7787'), 'L': hexc('e3e9f2'), 'R': hexc('d8342d'),
         'r': hexc('8f1d1a'), 'Y': hexc('ffd23f'), 'B': hexc('4a3426')},
    a=[
        "......KRK.......",
        ".....KRRrK......",
        "....KKKKKKK.....",
        "...KLLLLLLSK....",
        "...KLSSSSSsK....",
        "...KSKKKKKsK....",
        "...KSKYKYKsK.KK.",
        "...KSSSSSSsK.KLK",
        "..KKKKKKKKKKKKLK",
        ".KRRRRYRRRRRKKSK",
        ".KRrRYYYRRRrKSKK",
        ".KRrRRYRRRRrKSK.",
        ".KRrRRRRRRRrKK..",
        "..KKSK..KSKKK...",
        "..KSSK..KSSK....",
        "..KKKK..KKKK....",
    ],
    b={6: "...KSKKKKKsK.KK."},
)

# World 4 - TOMORROW'S WORLD -----------------------------------------------
E['w4_walker'] = dict(
    pal={'K': OUTLINE, 'G': hexc('5ee07a'), 'g': hexc('2f9e55'), 'L': hexc('b6ffb8'), 'W': hexc('ffffff'),
         'P': hexc('2a1a3a')},
    a=[
        "................",
        "................",
        "................",
        ".....KKKKKK.....",
        "....KLLGGGGK....",
        "...KLGGGGGGgK...",
        "...KGKWWKWWKK...",
        "..KGGKWPKWPKgK..",
        "..KGGGKKGKKGgK..",
        "..KGGGGGGGGGgK..",
        ".KGGGKPPPPKGGgK.",
        ".KGGGGKKKKGGGgK.",
        ".KgGGGGGGGGGggK.",
        "..KggggggggggK..",
        ".KgK.KgK.KgK.KK.",
        ".KK..KK..KK.....",
    ],
    b={13: "..KggggggggggK..", 14: "..KgK.KgK.KgK.K.", 15: "..KK..KK..KK...."},
)

E['w4_flyer'] = dict(
    pal={'K': OUTLINE, 'M': hexc('c8d0dc'), 'm': hexc('8a94a6'), 'C': hexc('7ff3ff'), 'c': hexc('2ab0d8'),
         'O': hexc('ff9a2e'), 'G': hexc('5ee07a'), 'Y': hexc('ffe066')},
    a=[
        "................",
        "................",
        "......KKKK......",
        ".....KCCCcK.....",
        "....KCCGGCcK....",
        "....KCGKGKcK....",
        "..KKKKKKKKKKKK..",
        ".KMMMMMMMMMMMmK.",
        "KMMOMMOMMOMMOMmK",
        ".KmmmmmmmmmmmmK.",
        "..KKKKKKKKKKKK..",
        ".....KYYYYK.....",
        "......KYYK......",
        "................",
        "................",
        "................",
    ],
    b={8: "KMMMOMMOMMOMMOmK", 11: "......KYYK......", 12: "................"},
)

E['w4_jumper'] = dict(
    pal={'K': OUTLINE, 'P': hexc('b46cff'), 'p': hexc('7136c4'), 'L': hexc('e2c4ff'), 'W': hexc('ffffff'),
         'Y': hexc('ffe066')},
    a=[
        "................",
        "......K..K......",
        ".....KYKKYK.....",
        "......KKKK......",
        ".....KKPPKK.....",
        "....KLLPPPPK....",
        "...KLPPPPPPpK...",
        "...KPKWKKWKpK...",
        "..KPPKWKKWKppK..",
        "..KPPPPPPPPppK..",
        "..KPPPKKKKPppK..",
        "..KpPPPPPPPppK..",
        "...KpppppppK....",
        "...KKpK.KpKK....",
        "..KppK...KppK...",
        "..KKKK...KKKK...",
    ],
    b={},
)

E['w4_shooter'] = dict(
    pal={'K': OUTLINE, 'M': hexc('c8d0dc'), 'm': hexc('8a94a6'), 'O': hexc('ff9a2e'), 'o': hexc('c4601a'),
         'C': hexc('4fa8ff'), 'W': hexc('ffffff')},
    a=[
        "................",
        "................",
        "................",
        "................",
        ".....KKKKK......",
        "....KMMMMmKKKKKK",
        "...KMKKKKmMMMMMK",
        "...KMKCWCKmMMMCK",
        "...KMKCCCKmMMMCK",
        "...KMKKKKmKKKKKK",
        "....KmmmmmK.....",
        ".....KKKKK......",
        "....KOOOOoK.....",
        "...KMMMMMMmK....",
        "..KMMMMMMMMmK...",
        "..KKKKKKKKKKK...",
    ],
    b={7: "...KMKCWCKmMMMWC", 8: "...KMKCCCKmMMMWC"},
)

E['w4_guardian'] = dict(
    pal={'K': OUTLINE, 'M': hexc('c8d0dc'), 'm': hexc('8a94a6'), 'O': hexc('ff9a2e'), 'o': hexc('c4601a'),
         'C': hexc('4fa8ff'), 'c': hexc('2557b8'), 'W': hexc('ffffff'), 'R': hexc('ff3355')},
    a=[
        "...K........K...",
        "...KRK....KRK...",
        "....KK....KK....",
        "..KKKKKKKKKKKK..",
        ".KMMMMMMMMMMMmK.",
        ".KMKKKKKKKKKKmK.",
        ".KMKCCWKKCCWKmK.",
        ".KMKKKKKKKKKKmK.",
        "KKKKKKKKKKKKKKKK",
        "KOOMMMMMMMMMMooK",
        "KOoMKKKKKKKKMooK",
        "KOoMKCCCCCCKMooK",
        "KooMKKKKKKKKMooK",
        ".KKmMMK..KMMmKK.",
        "..KMMMK..KMMMK..",
        "..KKKKK..KKKKK..",
    ],
    b={6: ".KMKCWCKKCWCKmK.", 11: "KOoMKCWCCWCKMooK"},
)


def build_enemies():
    for name, d in E.items():
        a = from_ascii(d['a'], d['pal'])
        if d['b']:
            b = from_ascii(override(d['a'], d['b']), d['pal'])
        else:
            b = shift(a, 0, 1)
        sheet([a, b]).save(os.path.join(OUT, f'{name}.png'))


if __name__ == '__main__':
    build_player()
    build_enemies()
    print('characters ok')
