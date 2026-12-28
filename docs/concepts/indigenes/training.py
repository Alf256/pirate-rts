"""Camp de dressage des ouistitis : il remplace le camp de chasseurs."""
from pathlib import Path

from buildings import stake
from props import *


def hoop(t, x, y, r, color):
    """Cerceau de vannerie au bout d'un piquet."""
    t.log(x, y + 210, x, y + r, 13)
    t.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{INK}" stroke-width="34"/><circle cx="{x}" cy="{y}" r="{r}" fill="none" stroke="{color}" stroke-width="17"/>')
    for i in range(8):
        a = i / 8 * math.tau
        t.line([(x + math.cos(a) * (r - 10), y + math.sin(a) * (r - 10)), (x + math.cos(a) * (r + 10), y + math.sin(a) * (r + 10))], 9, BONE)


def face(t):
    """Tête de ouistiti, en or sur l'écu."""
    for k in (-1, 1):
        t.flat([(k * 20, -28, 1), (k * 56, -44, 1), (k * 48, -20, 1), (k * 60, -6, 1), (k * 44, 6, 1), (k * 22, 12, 1)], BONE)
    t.raw(f'<ellipse cx="0" cy="0" rx="34" ry="38" fill="{GOLD}"/>')
    for k in (-1, 1):
        t.raw(f'<circle cx="{k * 13}" cy="-4" r="8" fill="{DARK}"/>')
    t.line([(-12, 18), (0, 24), (12, 18)], 6)


def training_camp():
    t = Toon(1100, 1180, 12)
    t.meadow()
    path(t)
    dirt(t, 550, 860, 480, 215)
    t.flat([(230, 850), (520, 940), (870, 890), (1000, 810), (900, 740), (300, 740)], '#8b5d33')
    for i, h in enumerate((90, 104, 116)):
        stake(t, 120 + i * 48, 742 + i * 8, h)
        stake(t, 980 - i * 48, 742 + i * 8, h)
    hut(t, 550, 806, 215, 150, 330, 4, 6, GOLD, 0, LEAF, HIDE)
    emblem(t, 550, 492, 1.0, lambda: face(t))
    # Portique : une perche, une corde à fruit, un ouistiti dessus.
    for x in (92, 330):
        t.log(x, 1010, x + (14 if x < 200 else -14), 700, 14)
    t.log(66, 706, 356, 706, 13)
    t.rope(106, 712, 22, 11, turns=2)
    t.rope(316, 712, 22, 11, turns=2)
    t.line([(250, 712), (250, 800)], 16, INK)
    t.line([(250, 712), (250, 800)], 7, '#e3c98d')
    fruit(t, 250, 822, 27, MANGO)
    monkey(t, 176, 698, .8)
    # Le cerceau et celui qui le traverse.
    hoop(t, 878, 800, 92, RED)
    monkey(t, 878, 862, .74, True)
    # Établi où ils apprennent le marteau.
    t.log(480, 1040, 480, 962, 13)
    t.log(640, 1040, 640, 962, 13)
    t.form([(446, 938, 1), (674, 938, 1), (684, 972, 1), (436, 972, 1)], '#b9814e', ink=INK, w=10, cast=(0, 8), rim=5)
    t.log(530, 930, 600, 870, 10)
    t.form([(566, 842, 1), (610, 838, 1), (642, 878, 1), (606, 902, 1)], '#a9a590', ink=INK, w=9, cast=(8, 6), rim=4)
    basket(t, 756, 1050, 58, 90, (MANGO, GUAVA, PLUM, MANGO))
    monkey(t, 372, 1066, .86, False, True)
    fruit(t, 836, 1056, 18, GUAVA)
    t.rock(1022, 930, 36)
    t.bush(52, 560, 40)
    t.bush(1040, 660, 46)
    return t


if __name__ == '__main__':
    (Path(__file__).parent / 'camp-dressage.svg').write_text(training_camp().svg())
