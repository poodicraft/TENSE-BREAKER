"""Level builder, reachability checker and preview renderer.

Legend (see scripts/level/level.gd):
  #  solid ground       =  one-way platform   ^  spikes       x  crumbling block
  b  bridge block (appears after answering at a B switch)     :  background wall
  o  coin   *  time shard   +  heart   C  checkpoint   P  player start   E  exit
  D  grammar gate   T  timed grammar gate   B  bridge switch   ?  question chest
  S  golden scroll  J  spring   M---  horizontal mover   V|||  vertical mover
  L  laser (from ceiling down)   t  torch (light)
  w  walker  f  flyer  j  jumper  s  shooter  G  grammar guardian
  K  boss   c  boss crystal spot
"""
import os
from PIL import Image, ImageDraw

SOLID = set('#xb')
STAND_ON = set('#=xbJ')


class Level:
    def __init__(self, name, w, h=23, **meta):
        self.name = name
        self.w, self.h = w, h
        self.g = [[' '] * w for _ in range(h)]
        self.meta = meta
        self.tips = []

    # ---------------------------------------------------------------- edit
    def set(self, x, y, ch):
        if 0 <= x < self.w and 0 <= y < self.h:
            self.g[y][x] = ch

    def get(self, x, y):
        if 0 <= x < self.w and 0 <= y < self.h:
            return self.g[y][x]
        return '#' if y >= self.h else ' '

    def fill(self, x0, y0, x1, y1, ch):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.set(x, y, ch)

    def ground(self, x0, x1, top, ch='#'):
        self.fill(x0, top, x1, self.h - 1, ch)

    def block(self, x0, y0, x1, y1):
        self.fill(x0, y0, x1, y1, '#')

    def plat(self, x, y, n, ch='='):
        for i in range(n):
            self.set(x + i, y, ch)

    def coins(self, x, y, n, step=1):
        for i in range(n):
            self.set(x + i * step, y, 'o')

    def arc(self, x, y, n):
        """Coin arc for a jump starting at (x, y)."""
        for i in range(n):
            t = i / max(1, n - 1)
            dy = int(round(-3 * 4 * t * (1 - t)))
            self.set(x + i, y + dy, 'o')

    def mover_h(self, x, y, track):
        self.set(x, y, 'M')
        for i in range(1, track + 1):
            self.set(x + i, y, '-')

    def mover_v(self, x, y, track):
        self.set(x, y, 'V')
        for i in range(1, track + 1):
            self.set(x, y + i, '|')

    def tip(self, x, y, text):
        self.tips.append((x, y, text))

    def clear(self, x0, y0, x1, y1):
        self.fill(x0, y0, x1, y1, ' ')

    # ---------------------------------------------------------------- output
    def save(self, folder):
        lines = [f'{k}={v}' for k, v in self.meta.items()]
        for (x, y, t) in self.tips:
            lines.append(f'tip={x},{y},{t}')
        lines.append('---')
        for row in self.g:
            lines.append(''.join(row).rstrip() or '.')
        with open(os.path.join(folder, self.name + '.txt'), 'w') as f:
            f.write('\n'.join(lines) + '\n')

    def count(self, ch):
        return sum(r.count(ch) for r in self.g)

    # ---------------------------------------------------------------- checks
    def standable(self):
        """Cells where the player's feet can rest (empty cell above something to stand on)."""
        cells = set()
        for y in range(self.h):
            for x in range(self.w):
                c = self.g[y][x]
                if c in SOLID or c == '^':
                    continue
                below = self.get(x, y + 1)
                if below in STAND_ON:
                    cells.add((x, y))
        # moving platforms: every track cell (and start) is standable one row above
        for y in range(self.h):
            for x in range(self.w):
                c = self.g[y][x]
                if c == 'M':
                    i = 0
                    while True:
                        for k in range(3):
                            cells.add((x + i + k, y - 1))
                        i += 1
                        if self.get(x + i, y) != '-':
                            break
                if c == 'V':
                    j = 0
                    while True:
                        for k in range(3):
                            cells.add((x + k, y + j - 1))
                        j += 1
                        if self.get(x, y + j) != '|':
                            break
        return cells

    def reach(self, jump_up=3, run=5):
        stand = self.standable()
        start = None
        for y in range(self.h):
            for x in range(self.w):
                if self.g[y][x] == 'P':
                    start = (x, y)
        assert start, 'no P'
        seen = {start}
        todo = [start]
        while todo:
            x, y = todo.pop()
            spring = self.get(x, y + 1) == 'J' or self.get(x, y) == 'J'
            up_max = 9 if spring else jump_up
            for (tx, ty) in stand:
                if (tx, ty) in seen:
                    continue
                dy = y - ty  # positive = target higher
                dx = abs(tx - x)
                if dy > up_max:
                    continue
                if dy >= 0:
                    lim = run - max(0, dy - 1) if not spring else run + 1
                else:
                    lim = run + min(4, -dy)
                if dx > lim:
                    continue
                # crude path check: no solid wall at mid-height between
                blocked = False
                step = 1 if tx > x else -1
                top = min(y, ty) - (1 if dy >= 0 else 0)
                for xx in range(x + step, tx, step):
                    if self.get(xx, top) in SOLID and self.get(xx, top - 1) in SOLID and dy <= 0:
                        blocked = True
                        break
                if blocked:
                    continue
                seen.add((tx, ty))
                todo.append((tx, ty))
        return seen

    def check(self, jump_up=3, run=5):
        seen = self.reach(jump_up, run)
        problems = []
        for y in range(self.h):
            for x in range(self.w):
                c = self.g[y][x]
                if c in 'E*CDTBS?':
                    dys = (0, 1, -1, -2) if c in 'ECDTB' else (0, 1, 2, 3, -1)
                    if not any((x + dx, y + dy) in seen for dx in (-1, 0, 1) for dy in dys):
                        problems.append((c, x, y))
        return problems

    # ---------------------------------------------------------------- preview
    def render(self, path):
        cols = {'#': (130, 90, 60), '=': (220, 170, 110), '^': (200, 200, 220), 'x': (120, 70, 40),
                'b': (255, 210, 60), ':': (60, 60, 80), 'o': (255, 220, 0), '*': (90, 255, 220),
                '+': (255, 60, 90), 'C': (90, 255, 160), 'P': (60, 140, 255), 'E': (180, 100, 255),
                'D': (70, 90, 170), 'T': (200, 80, 70), 'B': (255, 230, 120), '?': (170, 100, 40),
                'S': (255, 240, 160), 'J': (255, 80, 110), 'M': (255, 140, 240), '-': (90, 40, 90),
                'V': (255, 140, 240), '|': (90, 40, 90), 'L': (255, 0, 200), 't': (255, 160, 40),
                'w': (255, 60, 60), 'f': (255, 120, 60), 'j': (255, 90, 160), 's': (220, 40, 40),
                'G': (160, 0, 0), 'K': (255, 0, 0), 'c': (255, 255, 0)}
        s = 4
        img = Image.new('RGB', (self.w * s, self.h * s), (25, 25, 40))
        d = ImageDraw.Draw(img)
        for y in range(self.h):
            for x in range(self.w):
                c = self.g[y][x]
                if c in cols:
                    d.rectangle((x * s, y * s, x * s + s - 1, y * s + s - 1), fill=cols[c])
        img.save(path)
