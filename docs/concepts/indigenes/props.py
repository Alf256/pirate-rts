"""Objets et personnages communs aux scènes du troisième style."""
from pueblo import *

SKIN, SHINE, HAIR, BLUE = '#a9623a', '#dd9a63', '#2b2027', '#2684c9'
FUR, HIDE, LEAF = '#9c7d5e', '#c98d54', '#7aa838'
MANGO, GUAVA, PLUM = '#ffa927', '#e8412f', '#9a4fb0'
FLAT = {'cast': (0, 0), 'rim': 0}


def tube(t, pts, r, color, w=9, ink=DARK):
    """Membre ou corde : trait épais ombré d'un côté."""
    t.line(pts, r * 2 + w * 2, ink)
    t.line(pts, r * 2, mix(color, '#2a1030', .36))
    t.push(-r * .22, -r * .22)
    t.line(pts, r * 1.45, color)
    t.pop()


def path(t):
    """Bas de l'image : un chemin de terre bordé d'herbe."""
    edge = [(-20, 1080, 1)] + [(x, 1086 + (rnd.uniform(6, 34) if i % 2 else -rnd.uniform(0, 14)), 1) for i, x in enumerate(range(10, 1110, 42))] + [(1130, 1080, 1), (1130, 1220, 1), (-20, 1220, 1)]
    for dy, c in ((-20, '#4d7d0e'), (-2, '#a9793a'), (18, '#d9a955')):
        t.flat([(x, y + dy, 1) for x, y, _ in edge], c)
    for x, y, r in ((120, 1150, 30), (470, 1165, 24), (820, 1148, 34), (1010, 1166, 20)):
        t.raw(f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{r * .35}" fill="#b98540"/>')


def dirt(t, cx, cy, rx, ry):
    t.flat(jag(cx + 20, cy + 14, rx + 24, ry + 22, 22, .07, 2), '#4d7d0e')
    t.flat(jag(cx, cy, rx, ry, 24, .06, 5), '#a9793a')
    t.flat(jag(cx - 6, cy - 12, rx - 32, ry - 24, 24, .05, 6), '#cf9f55')


def wave(t, x, y, s, w=9):
    t.line([(x - s, y), (x - s * .3, y - 9), (x + s * .3, y + 3), (x + s, y - 6)], w, '#c9f5e6')


def fire(t, x, y, s=1.0):
    t.push(x, y, 0, s, s)
    t.flat([(-76, 6), (0, 30), (80, 6), (0, -16)], '#8b5d33')
    t.form([(-40, 0), (-52, -46), (-30, -34), (-18, -88, 1), (6, -50), (20, -72, 1), (28, -30), (42, -40, 1), (36, 0)], '#ff8a1e', light=[[(-24, 0), (-22, -28), (-4, -46), (14, -26), (20, 0)]], ink='#8c2a12', w=8, **FLAT)
    for a, b, r in ((-54, 0, 21), (-26, 16, 22), (12, 18, 23), (46, 2, 21)):
        t.rock(a, b, r)
    t.pop()


def fruit(t, x, y, r, color):
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{mix(color, "#2a1030", .36)}" stroke="{INK}" stroke-width="6"/><circle cx="{x - r * .16}" cy="{y - r * .18}" r="{r * .74}" fill="{color}"/><ellipse cx="{x - r * .34}" cy="{y - r * .4}" rx="{r * .28}" ry="{r * .2}" fill="#fff3c0"/>')


def basket(t, x, y, w, h, fruits=()):
    n = len(fruits)
    for i, c in enumerate(fruits):
        k = i - (n - 1) / 2
        fruit(t, x + k * w * 1.6 / max(n, 1), y - h - 6 + abs(k) * 5 - (12 if i % 2 else 0), w * .33, c)

    def weave():
        for i in range(1, 4):
            yy = y - h + h * i / 3.6
            t.line([(x - w, yy), (x, yy + w * .26), (x + w, yy)], 6, mix('#d9a24a', INK, .6))
        t.line([(x - w, y - h * .56), (x, y - h * .56 + w * .26), (x + w, y - h * .56)], 14, JADE)
    t.form([(x - w, y - h, 1), (x, y - h + w * .28), (x + w, y - h, 1), (x + w * .76, y - 4), (x, y + w * .18), (x - w * .76, y - 4)], '#d9a24a', ink=INK, w=9, cast=(w * .3, 6), rim=6, inner=weave)


def pot(t, x, y, r, c):
    t.form([(x - r * .55, y - r * 1.75, 1), (x + r * .55, y - r * 1.75, 1), (x + r * .42, y - r * 1.4), (x + r, y - r * .7), (x + r * .6, y + r * .1), (x, y + r * .2), (x - r * .6, y + r * .1), (x - r, y - r * .7), (x - r * .42, y - r * 1.4)], c, ink=INK, w=8, cast=(r * .32, 5), rim=6,
           inner=lambda: t.line([(x - r + r * .4 * i, y - r * (.55 if i % 2 else .88), 1) for i in range(6)], 7, BONE))


def emblem(t, x, y, s=1.0, inner=None):
    t.push(x, y, 0, s, s)
    t.form([(-62, -58), (0, -84), (64, -58), (76, 6), (50, 62), (2, 86), (-48, 62), (-74, 6)], JADE, ink=INK, w=10, cast=(11, 10), rim=6, inner=inner or (lambda: sun(t, 0, 0, 25)))
    t.pop()


def fish(t, x, y, s, angle=0, color='#3fb4c9'):
    t.push(x, y, angle, s, s)
    t.form([(-60, 2), (-26, -28), (22, -20), (44, -4), (76, -34, 1), (68, 0), (78, 34, 1), (42, 8), (18, 26), (-28, 28)], color, [[(-70, 8), (0, 12), (60, 6), (90, 50, 1), (-70, 60, 1)]], [[(-34, -12), (-8, -20), (14, -14), (-10, -8)]], w=9, **FLAT)
    t.line([(-26, -20), (-16, 2), (-26, 22)], 6)
    t.raw(f'<circle cx="-40" cy="-4" r="8" fill="#fff" stroke="{DARK}" stroke-width="5"/><circle cx="-41" cy="-4" r="3" fill="{DARK}"/>')
    t.pop()


def spear(t, x1, y1, x2, y2, s=1.0):
    t.log(x1, y1, x2, y2, 8 * s, w=8)
    t.push(x2, y2, math.degrees(math.atan2(y2 - y1, x2 - x1)) + 90, s, s)
    t.form([(-20, 6, 1), (-22, -20), (0, -66, 1), (22, -20), (20, 6, 1)], '#d8d5c4', [[(0, 20, 1), (0, -80, 1), (40, -60, 1), (40, 20, 1)]], ink=INK, w=8, **FLAT)
    t.rope(0, 10, 13, 9, turns=2)
    t.pop()


def canoe(t, x, y, s=1.0, band=JADE, angle=0):
    t.push(x, y, angle, s, s)
    t.line([(-140, 56), (0, 70), (146, 50)], 11, '#c9f5e6')
    t.form([(-138, -40), (0, -16), (140, -46), (80, 16), (-80, 16)], '#4a2716', ink=INK, w=8, **FLAT)
    t.form([(-178, -72, 1), (-116, -14), (0, 2), (118, -18), (182, -80, 1), (154, 10), (90, 52), (-84, 54), (-154, 14)], '#a5683a', ink=INK, w=10, cast=(6, 16), rim=7,
           inner=lambda: t.line([(-96 + 21 * i, 32 if i % 2 else 17, 1) for i in range(10)], 8, band))
    t.pop()


# Personnages : mêmes proportions que le guerrier, repère au milieu du visage ou du buste.

def flesh(t, pts, dark=(), light=(), w=11):
    t.form(pts, SKIN, dark, (), ink=DARK, w=w, cast=(10, 12), rim=0, inner=lambda: [t.flat(p, SHINE) for p in light] and None)


def head(t, x, y, s=1.0, anger=1.0, mouth=0, paint=RED, flip=False, look=6):
    """Tête carrée aux cheveux noirs droits. `mouth` : de -1, dur, à 1, malin."""
    t.push(x, y, 0, -s if flip else s, s)
    t.form([(-142, -110), (-86, -180), (20, -194), (112, -160), (148, -80), (146, 60), (112, 112, 1), (-118, 112, 1), (-150, 40)], HAIR, light=[[(-120, 30), (-108, -60), (-92, -60), (-96, 60)]], ink=DARK, w=11, **FLAT)
    flesh(t, [(-116, -60), (-24, -88), (96, -70), (122, -28), (114, 28), (120, 58), (90, 102, 1), (-6, 112, 1), (-78, 78), (-124, 14)],
          [[(-140, -100, 1), (150, -100, 1), (130, -34), (20, -42), (-90, -22), (-130, 30, 1)], [(-116, 36), (-64, 56), (8, 86), (76, 72), (146, 10, 1), (146, 130, 1), (-126, 130, 1)]], [[(-80, 26), (-40, 20), (-34, 40), (-66, 48)]])
    for ex, ey, k, tilt in ((-32, -10, 1, 1), (68, -14, .9, -1)):
        a = 14 * anger * tilt
        t.raw(f'<path d="M{ex - 38 * k} {ey - 8 - a}L{ex + 36 * k} {ey - 8 + a}Q{ex + 30 * k} {ey + 24} {ex} {ey + 24}Q{ex - 32 * k} {ey + 22} {ex - 38 * k} {ey - 8 - a}Z" fill="#fff6dc" stroke="{DARK}" stroke-width="7" stroke-linejoin="round"/><circle cx="{ex + look}" cy="{ey + 7}" r="9" fill="{DARK}"/>')
        t.line([(ex - 48 * k, ey - 18 - a * 1.25), (ex + 44 * k, ey - 18 + a * 1.1)], 16)
    t.line([(30, -4), (46, 28), (20, 34)], 8)
    if mouth > 0:
        t.line([(-28, 58), (12, 76), (56, 66), (72, 48)], 10)
        t.line([(66, 40), (78, 52)], 7)
    else:
        t.line([(-24, 70), (14, 56), (76, 62)], 11)
    for pts in ([(-108, 20), (-58, 32)], [(-102, 44), (-54, 52)], [(78, 26), (112, 16)]):
        t.line(pts, 11, paint)
    t.form([(-140, -34, 1), (-140, -120), (-80, -184), (20, -196), (112, -164), (148, -84), (142, -28, 1), (104, -58), (70, -42, 1), (30, -62), (-20, -40, 1), (-66, -62), (-104, -30, 1)], HAIR, light=[[(-100, -110), (-50, -158), (20, -168), (24, -154), (-36, -138), (-86, -96)]], ink=DARK, w=11, **FLAT)
    t.pop()


def torso(t, x, y, s=1.0):
    """Buste en V ; (x, y) : le milieu des épaules."""
    t.push(x, y, 0, s, s)
    flesh(t, [(-182, 40), (-112, 0), (88, 0), (178, 46), (182, 130), (138, 210), (100, 276), (-96, 276), (-128, 210), (-178, 130)],
          [[(48, 0, 1), (78, 90), (48, 180), (54, 290, 1), (208, 290, 1), (208, 0, 1)], [(-132, 148), (-52, 170), (0, 154), (58, 174), (138, 150), (128, 176), (58, 202), (0, 182), (-56, 200), (-126, 174)]],
          [[(-116, 80), (-42, 70), (-16, 96), (-34, 136), (-96, 136), (-126, 110)], [(24, 86), (78, 76), (92, 106), (68, 132), (28, 126)], [(-72, 210), (-24, 214), (-26, 238), (-68, 236)]])
    t.line([(0, 90), (-2, 154), (0, 270)], 8)
    t.line([(-126, 154), (-56, 176), (-1, 156), (60, 176), (132, 152)], 8)
    for i in range(9):
        a = math.pi * (i + .5) / 9
        c = (GOLD, JADE, BONE)[i % 3]
        t.form([(-math.cos(a) * 92 - 13, 14 + math.sin(a) * 56 - 10), (-math.cos(a) * 92 + 13, 14 + math.sin(a) * 56 - 10), (-math.cos(a) * 92 + 9, 14 + math.sin(a) * 56 + 18), (-math.cos(a) * 92 - 9, 14 + math.sin(a) * 56 + 18)], c, w=7, cast=(6, 5), rim=0)
    t.pop()


def legs(t, x, y, s=1.0, cuff=GOLD):
    """Jambes courtes ; (x, y) : entre les pieds, au sol."""
    t.push(x, y, 0, s, s)
    for a, side in ((-79, -1), (79, 1)):
        flesh(t, [(a - 52, -214), (a + 56, -214), (a + 58, -144), (a + 44, -78), (a + 40, -52), (a - 40, -52), (a - 46, -88), (a - 62, -154)], [[(a + 14, -224, 1), (a + 24, -134), (a + 6, -34, 1), (a + 90, -34, 1), (a + 90, -224, 1)]], [[(a - 36, -184), (a - 12, -188), (a - 10, -138), (a - 32, -128)]])
        flesh(t, [(a - 46, -62), (a + 40, -64), (a + 86, -30), (a + 90, -2), (a - 40, 0), (a - 62, -24)], [[(a - 60, -16, 1), (a + 100, -24, 1), (a + 100, 20, 1), (a - 60, 20, 1)]], [[(a - 24, -50), (a + 20, -52), (a + 30, -40), (a - 10, -36)]])
        for dx in (54, 74):
            t.line([(a + dx, -28), (a + dx + 3, -12)], 6)
        t.form([(a - 56, -114), (a + 56, -116), (a + 54, -76), (a - 52, -72)], cuff, [[(a + 12, -124, 1), (a + 70, -124, 1), (a + 70, -54, 1), (a + 8, -54, 1)]], ink=DARK, w=9, cast=(0, 0), rim=5)
    t.pop()


def fist(t, x, y, s=1.0):
    t.push(x, y, 0, s, s)
    flesh(t, [(-50, -22), (-26, -46), (26, -46), (52, -18), (46, 30), (8, 46), (-38, 34)], [[(-32, 22), (18, 18), (70, -24, 1), (70, 70, 1), (-42, 60, 1)]], [[(-36, -22), (-16, -34), (-2, -26), (-24, -10)]], 10)
    for a in (-16, 6, 28):
        t.line([(a, -38), (a + 4, -10)], 7)
    t.pop()


def monkey(t, x, y, s=1.0, flip=False, sack=False):
    """Ouistiti chapardeur."""
    t.push(x, y, 0, -s if flip else s, s)
    tail = [(-20, -24), (-100, -8), (-146, -62), (-128, -128), (-82, -124), (-86, -88)]
    tube(t, tail, 15, '#d9bf95')
    for a, b, c, d in ((-72, -34, -66, 2), (-112, -46, -140, -20), (-162, -70, -130, -78), (-152, -122, -122, -106), (-104, -146, -102, -112)):
        t.line([(a, b), (c, d)], 14, '#5d4231')
    if sack:
        t.form([(-30, -96), (-112, -92), (-148, -150), (-132, -220), (-66, -246), (-6, -222), (8, -160)], BONE, ink=DARK, w=10, cast=(16, 14), rim=6, inner=lambda: sun(t, -72, -166, 17))
        for a, b, c in ((-104, -240, GOLD), (-68, -262, GOLD), (-30, -244, MANGO)):
            fruit(t, a, b, 20, c)
    for side in (-1, 1):
        tube(t, [(side * 20, -26), (side * 44, -14), (side * 40, 2), (side * 60, 4)], 11, FUR)
    t.form([(-42, -12), (-50, -72), (-26, -112), (28, -112), (52, -70), (42, -10), (0, 6)], FUR, light=(), ink=DARK, w=10, cast=(12, 8), rim=5, inner=lambda: t.raw('<ellipse cx="2" cy="-46" rx="24" ry="34" fill="#f3dfb6"/>'))
    if sack:
        tube(t, [(-26, -88), (-54, -92), (-40, -128)], 11, FUR)
        tube(t, [(30, -86), (72, -72), (92, -100)], 11, FUR)
    else:
        tube(t, [(-28, -86), (-60, -62), (-40, -36)], 11, FUR)
        tube(t, [(30, -86), (76, -96), (84, -140)], 11, FUR)
    for side in (-1, 1):
        t.form([(side * 44, -206, 1), (side * 104, -238, 1), (side * 92, -200, 1), (side * 128, -186, 1), (side * 96, -166, 1), (side * 114, -132, 1), (side * 46, -126, 1)], '#fdf6e2', [[(side * 40, -160, 1), (side * 140, -170, 1), (side * 140, -110, 1), (side * 40, -110, 1)]], ink=DARK, w=9, **FLAT)
    t.form([(-68, -160), (-52, -214), (0, -230), (54, -214), (70, -160), (48, -112), (0, -98), (-48, -112)], FUR, ink=DARK, w=10, cast=(12, 9), rim=6,
           inner=lambda: [t.flat([(-54, -150), (-44, -186), (-4, -170), (6, -170), (46, -186), (56, -150), (36, -112), (0, -102), (-36, -112)], '#f7e2b8'), t.flat([(-15, -240, 1), (0, -184, 1), (17, -240, 1)], '#fdf6e2')])
    for side in (-1, 1):
        t.raw(f'<circle cx="{side * 26}" cy="-152" r="17" fill="#ffb52e" stroke="{DARK}" stroke-width="7"/><circle cx="{side * 26 + 4}" cy="-150" r="8" fill="{DARK}"/><circle cx="{side * 26 - 1}" cy="-156" r="4" fill="#fff"/>')
        t.line([(side * 48, -184), (side * 8, -168)], 10)
    t.raw(f'<ellipse cx="1" cy="-131" rx="8" ry="6" fill="{DARK}"/>')
    t.line([(-20, -120), (4, -112), (28, -124)], 7)
    t.pop()
