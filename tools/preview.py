import sys, os
from PIL import Image
# usage: preview.py out.png scale files...
out, scale = sys.argv[1], int(sys.argv[2])
imgs = [Image.open(f).convert('RGBA') for f in sys.argv[3:]]
W = max(i.width for i in imgs)*scale + 8
H = sum(i.height*scale + 4 for i in imgs) + 4
bg = Image.new('RGBA', (W, H), (120, 140, 170, 255))
y = 4
for i in imgs:
    s = i.resize((i.width*scale, i.height*scale), Image.NEAREST)
    bg.paste(s, (4, y), s); y += s.height + 4
bg.save(out)
