"""Scierie et carrière, troisième style."""
from props import *

BLOCK, CLIFF = '#b9b29a', '#8f8a80'


def blade(t, pts):
    t.form(pts, '#8d99a0', [[(pts[0][0], 14, 1), (90, 14, 1), (90, 70, 1), (pts[0][0], 70, 1)]], ink=INK, w=8, **FLAT)


def axe(t, x, y, angle, s=1.0):
    """Hache de pierre ; (x, y) : le bas du manche."""
    t.push(x, y, angle, s, s)
    t.log(0, 0, 0, -210, 9)
    t.push(0, -178)
    blade(t, [(-26, -20, 1), (18, -24), (62, -46, 1), (72, 0), (60, 44, 1), (18, 22), (-26, 18, 1)])
    t.pop()
    t.rope(0, -178, 17, 11, turns=3)
    t.pop()


def pick(t, x, y, angle, s=1.0):
    """Pic à pointe de pierre."""
    t.push(x, y, angle, s, s)
    t.log(0, 0, 0, -210, 9)
    t.form([(-92, -150, 1), (-50, -192), (0, -206), (50, -192), (92, -150, 1), (46, -166), (0, -174), (-46, -166)], '#8d99a0', ink=INK, w=8, cast=(0, 8), rim=0)
    t.rope(0, -188, 17, 11, turns=3)
    t.pop()


def crossed(t, x, y, tool):
    """Deux outils en croix, chaque tranchant vers l'extérieur."""
    for side in (-1, 1):
        t.push(x, y, 0, side, 1)
        tool(t, -112, 122, 47, 1.62)
        t.pop()


def end(t, x, y, r):
    """Bout d'un tronc coupé."""
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="#7a5337" stroke="{INK}" stroke-width="9"/><circle cx="{x}" cy="{y}" r="{r * .76}" fill="#e2b06a"/><circle cx="{x - 2}" cy="{y - 2}" r="{r * .46}" fill="none" stroke="#a8713c" stroke-width="5"/><circle cx="{x - 2}" cy="{y - 2}" r="{r * .14}" fill="#a8713c"/>')


def trunk(t, x1, y1, x2, y2, r):
    t.log(x1, y1, x2, y2, r, '#7a5337', 9)
    end(t, x1, y1, r)


def planks(t, x, y, w, rows):
    for i in range(rows):
        yy, a = y - i * 26, 10 if i % 2 else -6
        t.form([(x - w + a, yy - 24, 1), (x + w + a, yy - 24, 1), (x + w + a, yy, 1), (x - w + a, yy, 1)], '#d9a24a' if i % 2 else '#c98d3f', ink=INK, w=8, cast=(0, 8), rim=4)
        t.line([(x - w * .5 + a, yy - 12), (x + w * .3 + a, yy - 13)], 5, '#8f5f2a')


def stump(t, x, y, r):
    t.form([(x - r, y - r, 1), (x + r, y - r, 1), (x + r * 1.05, y - 8), (x + r * 1.5, y + 14, 1), (x, y + 10), (x - r * 1.5, y + 14, 1), (x - r * 1.05, y - 8)], '#7a5337', [[(x + r * .3, y - r, 1), (x + r * .4, y + 30, 1), (x + r * 2, y + 30, 1), (x + r * 2, y - r, 1)]], ink=INK, w=9, cast=(0, 0), rim=5)
    t.raw(f'<ellipse cx="{x}" cy="{y - r}" rx="{r}" ry="{r * .42}" fill="#e2b06a" stroke="{INK}" stroke-width="8"/><ellipse cx="{x}" cy="{y - r}" rx="{r * .5}" ry="{r * .2}" fill="none" stroke="#a8713c" stroke-width="5"/>')


def loggers():
    t = Toon(1100, 1180, 41)
    t.meadow()
    path(t)
    dirt(t, 550, 860, 470, 200)
    t.flat([(230, 850), (520, 950), (870, 890), (1000, 810), (900, 740), (300, 740)], '#8b5d33')
    # Les troncs attendent, empilés derrière.
    for x, y in ((848, 800), (934, 800), (1020, 800), (891, 726), (977, 726), (934, 652)):
        end(t, x, y, 44)
    for x in (788, 1078):
        t.log(x, 850, x, 690, 12)
    hut(t, 490, 806, 206, 150, 330, 4, 6, BLUE)
    crossed(t, 490, 492, axe)
    emblem(t, 490, 492, .95, lambda: [t.flat([(-8, 44, 1), (-10, 8), (-46, 12), (-36, -18), (-24, -44), (0, -52), (26, -44), (40, -16), (46, 12), (10, 8), (10, 44, 1)], GOLD)])
    # Un tronc sur ses chevalets, à moitié scié.
    for x in (470, 730):
        t.log(x - 44, 1074, x + 34, 932, 12)
        t.log(x + 44, 1074, x - 34, 932, 12)
    trunk(t, 392, 958, 820, 958, 40)
    t.line([(604, 914), (604, 972)], 9, INK)
    t.push(604, 936, -7)
    t.form([(-116, -12, 1), (116, -12, 1), (116, 16, 1)] + [(116 - 14.5 * i, 32 if i % 2 else 16, 1) for i in range(1, 16)] + [(-116, 16, 1)], '#b9c4c8', ink=INK, w=7, **FLAT)
    for a in (-1, 1):
        t.log(a * 124, 26, a * 124, -58, 10)
    t.pop()
    t.flat(jag(604, 1062, 70, 18, 9, .2, 3), '#e8c27a')
    planks(t, 190, 1010, 118, 4)
    stump(t, 930, 1010, 46)
    axe(t, 1024, 838, -147, .92)
    t.bush(60, 820, 48)
    t.rock(330, 1060, 26)
    return t


def cube(t, x, y, w, h, color=BLOCK):
    """Bloc taillé : dessus clair, côté sombre."""
    t.form([(x - w, y - h, 1), (x - w + 22, y - h - 26, 1), (x + w + 22, y - h - 26, 1), (x + w + 22, y - 20, 1), (x + w, y, 1), (x - w, y, 1)], color,
           [[(x + w, y - h, 1), (x + w + 40, y - h - 46, 1), (x + w + 40, y, 1), (x + w, y + 10, 1)]], [[(x - w, y - h, 1), (x - w + 22, y - h - 26, 1), (x + w + 22, y - h - 26, 1), (x + w, y - h, 1)]], ink=INK, w=9, **FLAT)
    t.line([(x - w * .5, y - h * .55), (x - w * .1, y - h * .45)], 6, mix(color, INK, .5))


def cliff(t):
    """Paroi en gradins où l'on taille."""
    t.flat([(40, 800, 1), (120, 860, 1), (1060, 860, 1), (1090, 780, 1)], '#4d7d0e')
    steps = [(60, 820, 1), (84, 560, 1), (150, 520, 1), (170, 380, 1), (290, 330, 1), (420, 350, 1), (560, 290, 1), (720, 330, 1), (850, 300, 1), (940, 400, 1), (960, 530, 1), (1040, 570, 1), (1064, 820, 1)]
    t.form(steps, CLIFF, [[(960, 520, 1), (1100, 560, 1), (1100, 840, 1), (900, 840, 1), (880, 560, 1)], [(300, 560, 1), (330, 430, 1), (360, 840, 1), (250, 840, 1)], [(740, 520, 1), (800, 470, 1), (790, 840, 1), (720, 840, 1)]],
           [[(150, 520, 1), (170, 380, 1), (290, 330, 1), (280, 372, 1), (206, 404, 1), (196, 530, 1)], [(420, 350, 1), (560, 290, 1), (720, 330, 1), (700, 362, 1), (560, 330, 1), (430, 392, 1)], [(84, 560, 1), (150, 524, 1), (190, 540, 1), (110, 590, 1)]], ink=INK, w=11, cast=(0, 0), rim=8)
    for pts in ([(180, 640), (240, 650), (250, 710)], [(850, 420), (880, 480), (860, 530)], [(960, 650), (930, 700), (970, 740)], [(470, 420), (500, 470)]):
        t.line(pts, 8, mix(CLIFF, INK, .6))
    for x, y, s in ((230, 338, 30), (600, 306, 34), (800, 318, 26), (1010, 560, 26)):
        t.tuft(x, y, s, '#5f9a12')


def quarrymen():
    t = Toon(1100, 1180, 51)
    t.meadow()
    path(t)
    dirt(t, 550, 880, 490, 190)
    cliff(t)
    t.flat([(130, 850), (420, 950), (800, 910), (900, 830), (700, 780), (200, 780)], '#8b5d33')
    hut(t, 400, 860, 190, 140, 312, 4, 6, PLUM, 0, THATCH, '#c9c2ac')
    crossed(t, 400, 556, pick)
    emblem(t, 400, 556, .9, lambda: [t.flat([(-46, 30, 1), (-34, -14, 1), (-4, -40, 1), (34, -22, 1), (48, 30, 1)], GOLD), t.flat([(8, 30, 1), (2, -2, 1), (34, -22, 1), (48, 30, 1)], '#c98d1c')])
    # La chèvre lève un bloc.
    t.log(700, 980, 822, 560, 14)
    t.log(960, 980, 838, 560, 14)
    t.log(838, 940, 830, 560, 12)
    t.line([(830, 580), (830, 776)], 17, INK)
    t.line([(830, 580), (830, 776)], 8, '#e3c98d')
    cube(t, 820, 868, 58, 66)
    t.line([(830, 772), (762, 806), (762, 866)], 9, '#e3c98d')
    t.line([(830, 772), (878, 806), (878, 866)], 9, '#e3c98d')
    t.rope(830, 576, 30, 13, turns=3)
    # Blocs prêts et éclats.
    cube(t, 160, 1030, 74, 70)
    cube(t, 316, 1052, 66, 64, '#c9c2ac')
    cube(t, 226, 958, 66, 60, '#c9c2ac')
    cube(t, 640, 1050, 60, 60)
    for x, y, r in ((470, 1040, 26), (530, 1062, 18), (748, 1056, 22), (1000, 1010, 40), (1046, 1040, 24)):
        t.rock(x, y, r)
    pick(t, 930, 1060, 28, .8)
    t.bush(48, 880, 44)
    return t


if __name__ == '__main__':
    for name, draw in (('scierie', loggers), ('carriere', quarrymen)):
        (Path(__file__).parent / f'{name}.svg').write_text(draw().svg())
