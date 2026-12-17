"""Authors every stage of TENSE BREAKER and writes data/levels/*.txt."""
import json
import os
import sys
from levelkit import Level

ROOT = os.path.join(os.path.dirname(__file__), '..')
OUT = os.path.join(ROOT, 'data', 'levels')
os.makedirs(OUT, exist_ok=True)
H = 23


# =====================================================================  WORLD 1
def w1_1():
    L = Level('w1_1', 206, world=1, bg='w1', music='world1', tense='present_simple', dmin=1, dmax=1, timer=25)
    L.ground(0, 26, 18)
    L.set(2, 17, 'P')
    L.tip(5, 16, 'Move with A / D or the Arrow keys.|Move with the arrow buttons.')
    L.coins(8, 16, 5)
    L.tip(16, 16, 'Jump with SPACE, W or Up. Hold to jump higher!|Tap JUMP to jump. Hold it to jump higher!')
    L.block(20, 16, 26, 17)
    L.coins(21, 14, 5)
    # gap 27-29
    L.ground(30, 44, 17)
    L.arc(26, 14, 5)
    L.tip(32, 15, 'Jump on enemies to defeat them!')
    L.set(40, 16, 'w')
    # gap 45-48
    L.arc(45, 15, 4)
    L.ground(49, 72, 18)
    L.tip(53, 16, 'A Grammar Gate! Stand next to it and press E.|A Grammar Gate! Stand next to it and tap USE.')
    L.set(60, 17, 'D')
    L.set(65, 17, 'C')
    L.coins(67, 16, 4)
    # rising platforms with shard
    L.ground(73, 92, 18)
    L.plat(75, 15, 4)
    L.plat(80, 12, 4)
    L.coins(75, 14, 4)
    L.set(82, 10, '*')
    L.set(88, 13, 'f')
    L.set(93, 17, 'J')
    L.ground(93, 116, 18)
    L.block(96, 9, 105, 10)
    L.coins(97, 8, 3)
    L.set(101, 8, '?')
    L.set(104, 8, '*')
    L.tip(91, 16, 'Springs launch you high!')
    L.set(109, 17, 'w')
    # bridge over a wide pit
    L.set(114, 17, 'B')
    L.tip(111, 15, 'Answer at the crystal to build a bridge!')
    L.plat(117, 18, 12, 'b')
    L.ground(129, 151, 18)
    L.set(131, 17, 'C')
    L.set(141, 17, 'j')
    L.coins(136, 15, 8)
    L.set(147, 17, '+')
    # stairs
    L.ground(152, 154, 17)
    L.ground(155, 157, 16)
    L.ground(158, 161, 15)
    L.coins(152, 15, 3)
    L.coins(155, 14, 3)
    # gap 162-165
    L.arc(161, 13, 6)
    L.ground(166, 186, 16)
    L.tip(167, 14, 'Grammar Guardians cannot be stomped. Touch one to battle!')
    L.set(177, 15, 'G')
    L.ground(187, 205, 17)
    L.plat(189, 14, 5)
    L.set(191, 12, '*')
    L.coins(195, 15, 3)
    L.set(201, 16, 'E')
    return L


def w1_2():
    L = Level('w1_2', 232, world=1, bg='w1', music='world1', tense='present_simple', dmin=1, dmax=2, timer=22)
    L.ground(0, 20, 18)
    L.set(2, 17, 'P')
    L.coins(6, 16, 4)
    L.set(15, 17, 'j')
    L.ground(21, 24, 16)
    L.ground(25, 34, 18)
    L.fill(28, 18, 30, 18, '^')
    L.fill(27, 19, 31, 22, '#')
    L.plat(27, 14, 5)
    L.coins(27, 13, 5)
    L.tip(26, 15, 'Watch out for spikes!')
    L.ground(35, 48, 18)
    L.set(44, 17, 'w')
    L.set(40, 12, 'f')
    # moving platform over pit
    L.ground(49, 51, 18)
    L.mover_h(53, 17, 8)
    L.tip(48, 15, 'Ride the moving platform!')
    L.coins(55, 14, 6)
    L.ground(65, 84, 18)
    L.set(67, 17, 'C')
    L.set(74, 17, 'T')
    L.tip(69, 15, 'A TIMED gate: answer before time runs out!')
    L.set(80, 17, 'w')
    # tower of one-way platforms
    L.ground(85, 104, 18)
    L.plat(86, 15, 4)
    L.plat(91, 12, 4)
    L.plat(86, 9, 4)
    L.plat(91, 6, 4)
    L.set(93, 5, '*')
    L.coins(86, 8, 4)
    L.set(97, 10, 'f')
    L.set(100, 17, 'S')
    L.tip(98, 15, 'A Golden Scroll! It starts a bonus challenge.')
    # gaps with jumpers
    L.ground(108, 113, 17)
    L.ground(117, 122, 16)
    L.ground(126, 131, 17)
    L.set(119, 15, 'j')
    L.arc(104, 15, 5)
    L.arc(113, 14, 5)
    L.arc(122, 13, 5)
    L.ground(132, 156, 18)
    L.set(134, 17, 'C')
    L.set(140, 17, 'B')
    L.plat(143, 18, 9, 'b')
    L.clear(143, 18, 151, H - 1)
    L.plat(143, 18, 9, 'b')
    L.set(147, 14, '*')
    L.plat(145, 15, 5)
    L.ground(152, 170, 18)
    L.set(158, 17, 'w')
    L.set(164, 17, 'w')
    L.set(161, 12, 'f')
    L.set(168, 17, '?')
    # high road / low road
    L.ground(171, 200, 18)
    L.plat(171, 15, 3)
    L.block(176, 13, 186, 13)
    L.coins(177, 12, 7)
    L.set(185, 12, '*')
    L.set(180, 17, 'j')
    L.set(186, 17, 'D')
    L.set(191, 17, 'G')
    L.set(196, 17, '+')
    L.ground(201, 231, 17)
    L.fill(205, 17, 208, 17, '^')
    L.plat(204, 14, 6)
    L.coins(204, 13, 6)
    L.set(214, 16, 'G')
    L.set(220, 16, 'C')
    L.coins(222, 15, 4)
    L.set(227, 16, 'E')
    return L


def arena(name, world, bg, music, tense, boss, dmin, dmax, platforms='std', **extra):
    L = Level(name, 40, world=world, bg=bg, music=music, tense=tense, boss=boss, dmin=dmin, dmax=dmax, timer=25,
              **extra)
    L.ground(0, 39, 20)
    L.fill(0, 0, 0, 19, '#')
    L.fill(39, 0, 39, 19, '#')
    # Platforms are one-way ('=') and stacked in 3-tile (48 px) steps so a
    # normal jump (about 64 px high) always reaches the next level comfortably:
    # floor (row 20) -> low (row 17) -> middle (row 14) -> top (row 11).
    if platforms == 'std':
        L.plat(3, 17, 6)
        L.plat(31, 17, 6)
        L.plat(9, 14, 5)
        L.plat(26, 14, 5)
        L.plat(15, 11, 10)
        spots = [(3, 19), (36, 19), (19, 19), (5, 16), (34, 16), (11, 13), (28, 13), (19, 10)]
    else:  # 'high': two separate top ledges, open middle
        L.plat(3, 17, 5)
        L.plat(32, 17, 5)
        L.plat(9, 14, 4)
        L.plat(27, 14, 4)
        L.plat(14, 11, 4)
        L.plat(22, 11, 4)
        spots = [(3, 19), (36, 19), (19, 19), (5, 16), (34, 16), (10, 13), (29, 13), (15, 10), (24, 10)]
    L.set(4, 19, 'P')
    L.set(30, 19, 'K')
    for (x, y) in spots:
        L.set(x, y, 'c')
    return L


def w1_boss():
    return arena('w1_boss', 1, 'w1', 'boss', 'present_simple', 'routine', 1, 2)


# =====================================================================  WORLD 2
def w2_1():
    L = Level('w2_1', 226, world=2, bg='w2', music='world2', tense='present_progressive', dmin=1, dmax=2, timer=22)
    L.ground(0, 22, 18)
    L.set(2, 17, 'P')
    L.coins(6, 16, 5)
    L.set(8, 17, 'o')
    L.ground(23, 40, 17)
    L.set(26, 16, 'L')
    L.fill(26, 0, 26, 3, '#')
    L.set(26, 4, 'L')
    L.set(26, 16, ' ')
    L.tip(21, 15, 'Lasers blink on and off. Time your run!')
    L.set(33, 16, 's')
    L.tip(30, 14, 'Turrets fire bolts. Jump over them or stomp the turret!')
    L.coins(29, 15, 3)
    # moving platforms over a pit
    L.ground(41, 43, 17)
    L.mover_h(45, 16, 7)
    L.mover_h(57, 13, 7)
    L.coins(47, 13, 5)
    L.set(62, 10, '*')
    L.ground(55, 56, 21)
    L.fill(55, 21, 56, 22, '^')
    L.ground(68, 88, 17)
    L.set(70, 16, 'C')
    L.set(78, 16, 'D')
    L.set(84, 16, 'w')
    L.set(81, 11, 'f')
    # stair of pillars with lasers
    L.ground(89, 92, 15)
    L.ground(96, 99, 13)
    L.ground(103, 106, 15)
    L.ground(110, 113, 17)
    L.fill(93, 21, 109, 22, '^')
    L.ground(93, 109, 21)
    L.fill(93, 20, 109, 20, '^')
    L.coins(96, 11, 4)
    L.set(98, 8, '*')
    L.plat(96, 10, 4)
    L.ground(110, 134, 17)
    L.set(116, 16, 'S')
    L.fill(121, 0, 121, 3, '#')
    L.set(121, 4, 'L')
    L.fill(125, 0, 125, 3, '#')
    L.set(125, 4, 'L')
    L.set(130, 16, 's')
    L.ground(135, 162, 17)
    L.set(137, 16, 'C')
    L.set(143, 16, 'B')
    L.clear(146, 17, 157, H - 1)
    L.plat(146, 17, 12, 'b')
    L.set(151, 12, 'f')
    L.coins(147, 15, 10)
    L.set(160, 16, '?')
    L.ground(163, 190, 17)
    L.set(168, 16, 'w')
    L.set(175, 16, 'G')
    L.plat(179, 14, 5)
    L.set(181, 12, '*')
    L.set(186, 16, 'w')
    L.ground(191, 225, 17)
    L.set(195, 16, 'T')
    L.set(200, 16, '+')
    L.set(206, 16, 's')
    L.coins(209, 15, 6)
    L.set(220, 16, 'E')
    return L


def w2_2():
    L = Level('w2_2', 236, world=2, bg='w2', music='world2', tense='present_progressive', dmin=2, dmax=3, timer=20)
    L.ground(0, 18, 18)
    L.set(2, 17, 'P')
    L.set(12, 17, 'w')
    L.coins(5, 16, 4)
    # vertical movers up to a high road
    L.mover_v(20, 6, 11)
    L.tip(16, 16, 'Vertical lifts carry you up!')
    L.ground(19, 19, 18)
    L.ground(23, 24, 18)
    L.block(25, 7, 40, 8)
    L.coins(27, 6, 8)
    L.set(40, 5, '*')
    L.set(36, 6, 'w')
    L.set(33, 2, 'f')
    L.ground(25, 44, 18)
    L.set(30, 17, 's')
    L.set(38, 17, 'o')
    L.mover_v(41, 7, 9)
    L.ground(45, 62, 18)
    L.set(47, 17, 'C')
    L.set(52, 17, 'D')
    L.set(58, 17, 'w')
    # laser hall
    L.ground(63, 92, 18)
    for i, x in enumerate((66, 71, 76, 81, 86)):
        L.fill(x, 0, x, 3, '#')
        L.set(x, 4, 'L')
    L.coins(64, 16, 28, 1)
    L.set(90, 17, '+')
    L.set(78, 11, '*')
    L.plat(76, 12, 5)
    L.plat(70, 15, 4)
    # pit with moving platforms + turrets
    L.ground(93, 95, 18)
    L.mover_h(97, 17, 6)
    L.ground(107, 109, 15)
    L.set(108, 14, 'o')
    L.mover_h(111, 14, 6)
    L.ground(121, 140, 17)
    L.set(123, 16, 'C')
    L.set(129, 16, 'T')
    L.set(135, 16, 'G')
    L.ground(141, 160, 17)
    L.set(144, 16, 'B')
    L.clear(147, 17, 158, H - 1)
    L.plat(147, 17, 12, 'b')
    L.set(152, 11, 'f')
    L.ground(159, 175, 17)
    L.set(165, 16, 'S')
    L.plat(168, 14, 4)
    L.plat(172, 11, 4)
    L.set(174, 9, '*')
    L.set(170, 16, 'w')
    L.ground(176, 200, 17)
    L.fill(180, 17, 184, 17, '^')
    L.plat(179, 14, 7)
    L.set(186, 16, '?')
    L.set(192, 16, 's')
    L.ground(201, 235, 17)
    L.set(203, 16, 'C')
    L.set(209, 16, 'G')
    L.fill(214, 0, 214, 3, '#')
    L.set(214, 4, 'L')
    L.set(220, 16, 'w')
    L.coins(222, 15, 5)
    L.set(230, 16, 'E')
    return L


def w2_boss():
    return arena('w2_boss', 2, 'w2', 'boss', 'present_progressive', 'glitch', 1, 3, 'high')


# =====================================================================  WORLD 3
def w3_1():
    L = Level('w3_1', 230, world=3, bg='w3', music='world3', tense='past_simple', dmin=1, dmax=2, timer=22)
    L.ground(0, 20, 18)
    L.set(2, 17, 'P')
    L.coins(5, 16, 4)
    L.set(14, 17, 'w')
    L.tip(17, 16, 'Cracked blocks crumble when you stand on them!')
    L.plat(21, 18, 6, 'x')
    L.ground(27, 40, 18)
    L.set(36, 17, 's')
    L.set(37, 12, 'f')
    L.plat(41, 16, 4, 'x')
    L.plat(47, 14, 4, 'x')
    L.coins(47, 13, 4)
    L.set(49, 11, '*')
    L.ground(53, 72, 18)
    L.set(55, 17, 'C')
    L.set(61, 17, 'D')
    L.set(67, 17, 'w')
    # castle wall climb
    L.ground(73, 78, 16)
    L.ground(79, 84, 14)
    L.ground(85, 98, 12)
    L.set(90, 11, 's')
    L.coins(86, 10, 3)
    L.set(95, 11, '?')
    L.plat(99, 12, 3, 'x')
    L.plat(104, 12, 3, 'x')
    L.plat(109, 12, 3, 'x')
    L.ground(99, 113, 21)
    L.fill(99, 20, 113, 20, '^')
    L.set(128, 9, 'f')
    L.ground(114, 132, 14)
    L.set(116, 13, 'C')
    L.set(121, 13, 'S')
    L.set(127, 13, 'w')
    L.ground(133, 136, 16)
    L.ground(137, 160, 18)
    L.set(141, 17, 'B')
    L.clear(144, 18, 155, H - 1)
    L.plat(144, 18, 12, 'b')
    L.set(149, 13, 'f')
    L.plat(147, 15, 6)
    L.set(150, 13, '*')
    L.set(158, 17, '+')
    L.ground(161, 186, 18)
    L.set(165, 17, 'w')
    L.set(170, 17, 'T')
    L.set(176, 17, 'G')
    L.set(182, 17, 's')
    L.ground(187, 229, 17)
    L.set(189, 16, 'C')
    L.plat(192, 14, 5, 'x')
    L.plat(199, 11, 5, 'x')
    L.set(201, 9, '*')
    L.set(207, 16, 'w')
    L.coins(209, 15, 6)
    L.set(216, 16, 'G')
    L.set(224, 16, 'E')
    return L


def w3_2():
    L = Level('w3_2', 228, world=3, bg='w3c', music='world3', tense='past_simple', dmin=2, dmax=3, dark=1, timer=20)
    # cave ceiling everywhere
    L.fill(0, 0, 227, 2, '#')
    L.ground(0, 22, 18)
    L.set(2, 17, 'P')
    for x in range(8, 228, 12):
        if L.get(x, 3) == ' ':
            L.set(x, 3, 't')
    L.coins(6, 16, 4)
    L.set(16, 10, 'f')
    L.block(23, 3, 30, 9)
    L.ground(23, 34, 18)
    L.set(28, 17, 'w')
    L.plat(35, 18, 5, 'x')
    L.ground(40, 56, 18)
    L.fill(40, 3, 56, 5, '#')
    L.set(42, 17, 'C')
    L.set(48, 17, 'D')
    L.set(53, 17, 's')
    L.ground(57, 60, 16)
    L.ground(64, 67, 14)
    L.ground(71, 74, 12)
    L.set(73, 10, '*')
    L.ground(57, 80, 21)
    L.fill(61, 20, 80, 20, '^')
    L.ground(78, 98, 16)
    L.set(81, 15, 'w')
    L.set(88, 15, '?')
    L.set(92, 9, 'f')
    L.set(95, 15, 'w')
    L.ground(99, 101, 18)
    L.plat(103, 16, 3, 'x')
    L.plat(108, 14, 3, 'x')
    L.plat(113, 16, 3, 'x')
    L.set(109, 12, '*')
    L.ground(102, 118, 21)
    L.fill(102, 20, 118, 20, '^')
    L.ground(119, 140, 18)
    L.set(121, 17, 'C')
    L.set(127, 17, 'T')
    L.set(133, 17, 'G')
    L.set(138, 17, '+')
    L.ground(141, 166, 18)
    L.set(144, 17, 'B')
    L.clear(147, 18, 160, H - 1)
    L.plat(147, 18, 14, 'b')
    L.set(153, 10, 'f')
    L.plat(150, 15, 6)
    L.set(153, 14, '*')
    L.set(164, 17, 'S')
    L.ground(167, 190, 18)
    L.block(172, 3, 180, 11)
    L.set(170, 17, 's')
    L.set(184, 17, 'w')
    L.ground(191, 227, 17)
    L.set(193, 16, 'C')
    L.set(199, 16, 'G')
    L.set(205, 16, 'w')
    L.coins(208, 15, 6)
    L.set(216, 16, 'G')
    L.set(223, 16, 'E')
    return L


def w3_boss():
    return arena('w3_boss', 3, 'w3', 'boss', 'past_simple', 'king', 2, 3)


# =====================================================================  WORLD 4  (low gravity)
def w4_1():
    L = Level('w4_1', 236, world=4, bg='w4', music='world4', tense='future_simple', dmin=2, dmax=3, gravity=0.72,
              timer=20)
    L.ground(0, 20, 18)
    L.set(2, 17, 'P')
    L.tip(4, 15, 'Low gravity! You jump higher and float longer here.')
    L.coins(8, 14, 6)
    L.set(16, 17, 'j')
    L.ground(26, 36, 16)
    L.arc(20, 13, 7)
    L.set(31, 15, 'w')
    L.ground(42, 48, 14)
    L.set(45, 9, 'f')
    L.ground(54, 74, 17)
    L.set(56, 16, 'C')
    L.set(62, 16, 'D')
    L.set(68, 16, 's')
    L.plat(64, 13, 6)
    L.set(67, 11, '*')
    L.ground(75, 80, 17)
    L.mover_h(82, 15, 9)
    L.ground(76, 100, 21)
    L.fill(81, 20, 99, 20, '^')
    L.coins(84, 12, 8)
    L.set(90, 8, 'f')
    L.ground(101, 124, 17)
    L.fill(108, 0, 108, 3, '#')
    L.set(108, 4, 'L')
    L.fill(114, 0, 114, 3, '#')
    L.set(114, 4, 'L')
    L.set(104, 16, 'S')
    L.set(120, 16, 'j')
    L.ground(125, 150, 17)
    L.set(127, 16, 'C')
    L.set(132, 16, 'B')
    L.clear(135, 17, 148, H - 1)
    L.plat(135, 17, 14, 'b')
    L.set(141, 11, '*')
    L.plat(139, 13, 5)
    L.set(146, 12, 'f')
    L.ground(151, 178, 17)
    L.set(156, 16, 'G')
    L.set(162, 16, 's')
    L.set(168, 16, 'w')
    L.set(173, 16, '?')
    L.ground(179, 235, 17)
    L.set(181, 16, 'C')
    L.set(187, 16, 'T')
    L.plat(192, 13, 4)
    L.plat(198, 9, 4)
    L.set(200, 7, '*')
    L.set(205, 16, 'j')
    L.set(212, 16, 'G')
    L.set(218, 16, '+')
    L.coins(220, 15, 6)
    L.set(230, 16, 'E')
    return L


def w4_2():
    L = Level('w4_2', 240, world=4, bg='w4', music='world4', tense='future_simple', dmin=2, dmax=3, gravity=0.72,
              timer=18)
    L.ground(0, 14, 18)
    L.set(2, 17, 'P')
    L.set(8, 17, 'o')
    # floating asteroids over the void
    islands = [(19, 16, 5), (28, 13, 5), (37, 15, 4), (45, 12, 6)]
    for (x, y, n) in islands:
        L.block(x, y, x + n - 1, y + 1)
    L.coins(28, 12, 5)
    L.set(47, 11, 'j')
    L.set(33, 8, 'f')
    L.ground(56, 76, 17)
    L.set(58, 16, 'C')
    L.set(64, 16, 'D')
    L.set(70, 16, 's')
    L.plat(80, 15, 4, 'x')
    L.plat(87, 13, 4, 'x')
    L.plat(94, 11, 4, 'x')
    L.set(96, 9, '*')
    L.plat(101, 13, 4, 'x')
    L.plat(108, 15, 4, 'x')
    L.ground(116, 140, 17)
    L.set(118, 16, 'C')
    L.set(124, 16, 'G')
    L.set(130, 16, 'S')
    L.set(136, 16, 'w')
    L.set(138, 10, 'f')
    L.mover_v(143, 6, 10)
    L.block(149, 6, 162, 7)
    L.coins(150, 5, 8)
    L.set(160, 5, '*')
    L.ground(147, 166, 17)
    L.set(152, 16, 's')
    L.set(158, 16, 'j')
    L.set(164, 16, '?')
    L.ground(167, 192, 17)
    L.set(169, 16, 'C')
    L.set(174, 16, 'T')
    L.set(180, 16, 'B')
    L.clear(183, 17, 196, H - 1)
    L.plat(183, 17, 14, 'b')
    L.set(189, 10, 'f')
    L.ground(197, 239, 17)
    L.fill(199, 0, 199, 3, '#')
    L.set(199, 4, 'L')
    L.set(206, 16, 'G')
    L.set(212, 16, '+')
    L.set(216, 16, 'G')
    L.plat(220, 13, 5)
    L.set(222, 11, '*')
    L.set(227, 16, 'w')
    L.coins(229, 15, 4)
    L.set(235, 16, 'E')
    return L


def w4_boss():
    return arena('w4_boss', 4, 'w4', 'boss', 'future_simple', 'will', 2, 3, 'high', gravity=0.8)


def final():
    return arena('final', 5, 'vortex', 'final_boss', 'mixed', 'paradox', 2, 3)


ALL = [w1_1, w1_2, w1_boss, w2_1, w2_2, w2_boss, w3_1, w3_2, w3_boss, w4_1, w4_2, w4_boss, final]


def sprinkle(L, target):
    """Top up coins: small coin rows over flat ground that is free of other objects."""
    stand = L.standable()
    for start, width in ((6, 3), (12, 3), (3, 3), (9, 2), (15, 2)):
        x = start
        while L.count('o') < target and x < L.w - 8:
            for y in range(3, L.h - 1):
                row = [(x + i, y) for i in range(width)]
                if all(c in stand and L.get(*c) == ' ' and L.get(c[0], c[1] - 1) == ' ' for c in row) and \
                        all(L.get(x + i, y) == ' ' and L.get(x + i, y - 1) in (' ', 'o') for i in (-2, -1, width, width + 1)):
                    for (cx, cy) in row:
                        L.set(cx, cy - 1, 'o')
                    break
            x += 11


def main():
    preview = len(sys.argv) > 1
    bad = False
    routes = {}
    for fn in ALL:
        L = fn()
        if 'boss' not in L.meta:
            sprinkle(L, 45)
        L.save(OUT)
        low = float(L.meta.get('gravity', 1.0)) < 0.9
        # Jumps are checked against a copy of the real player physics
        # (levelkit.jump_table, matched to `tests -- jumpcheck`): a full jump
        # climbs 3 tiles in normal gravity and 4 in low gravity, with a few
        # pixels to spare so no jump needs pixel-perfect timing.
        grav = float(L.meta.get('gravity', 1.0))
        probs = L.check(jump_up=4 if low else 3, spring_up=8 if low else 9, gravity=grav)
        if 'boss' not in L.meta:
            routes[L.name] = L.route_jumps(jump_up=4 if low else 3, spring_up=8 if low else 9, gravity=grav)
        print(f'{L.name:10s} w={L.w} coins={L.count("o"):3d} shards={L.count("*")} gates={L.count("D")}+{L.count("T")} '
              f'enemies={sum(L.count(c) for c in "wfjsG")} problems={probs}')
        if L.count('*') not in (0, 3) and 'boss' not in L.meta:
            print('  !! shard count must be 3')
            bad = True
        if probs:
            bad = True
        if preview:
            L.render(os.path.join(sys.argv[1], L.name + '.png'))
    # every jump on the way to the exit, shards and scrolls, for the in-engine
    # test that performs each one with the real player (tests: -- routes)
    with open(os.path.join(ROOT, 'tests', 'level_routes.json'), 'w') as f:
        json.dump(routes, f, indent=0)
    print('route jumps:', {k: len(v) for k, v in routes.items()})
    if bad:
        sys.exit(1)


if __name__ == '__main__':
    main()
