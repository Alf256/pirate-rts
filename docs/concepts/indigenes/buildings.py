"""Chasseurs, cueilleurs et pêcheurs, troisième style."""
from props import *


def rack(t, x, y, w, h, color):
    """Peau tendue sur son cadre."""
    for a in (-1, 1):
        t.log(x + a * w, y, x + a * w * .92, y - h, 11)
    t.log(x - w * 1.2, y - h * .92, x + w * 1.2, y - h * .92, 11)
    top, low = y - h * .82, y - h * .1
    t.form([(x - w * .62, top, 1), (x, top + 16), (x + w * .62, top, 1), (x + w * .46, top + h * .22), (x + w * .74, low, 1), (x + w * .3, low - 14), (x, low + 20, 1), (x - w * .3, low - 14), (x - w * .74, low, 1), (x - w * .46, top + h * .22)], color,
           [[(x + w * .16, top, 1), (x + w * .1, low + 40, 1), (x + w * 1.2, low + 40, 1), (x + w * 1.2, top, 1)]], ink=INK, w=9, cast=(0, 0), rim=6)
    for k in (.3, .46):
        t.line([(x - w * .24, top + h * k), (x, top + h * k + 12), (x + w * .2, top + h * k)], 7, mix(color, INK, .6))
    for a, yy in ((-1, top + 6), (1, top + 6), (-1, low - 4), (1, low - 4)):
        t.line([(x + a * w * .62, yy), (x + a * w * .96, yy - 6)], 6, INK)


def stake(t, x, y, h):
    t.form([(x - 20, y, 1), (x - 21, y - h, 1), (x, y - h - 40, 1), (x + 21, y - h, 1), (x + 20, y, 1)], WOOD, [[(x + 4, y + 4, 1), (x + 4, y - h - 50, 1), (x + 40, y - h, 1), (x + 40, y + 4, 1)]], [[(x - 13, y - 14), (x - 13, y - h), (x - 6, y - h), (x - 6, y - 14)]], ink=INK, w=8, **FLAT)


def hunters():
    t = Toon(1100, 1180, 11)
    t.meadow()
    path(t)
    dirt(t, 550, 830, 460, 200)
    t.flat([(230, 850), (520, 940), (870, 890), (1000, 810), (900, 740), (300, 740)], '#8b5d33')
    for i, h in enumerate((120, 150, 172, 190)):
        stake(t, 142 + i * 48, 742 + i * 8, h)
        stake(t, 958 - i * 48, 742 + i * 8, h)
    for a, b in (((116, 690), (316, 700)), ((984, 690), (784, 700))):
        t.line([a, b], 22, INK)
        t.line([a, b], 11, '#e3c98d')
    hut(t, 550, 836, 220, 158, 340, 4, 6, RED, 0, LEAF, HIDE)
    # Lances croisées derrière l'emblème.
    spear(t, 420, 640, 676, 366, 1.15)
    spear(t, 680, 640, 424, 366, 1.15)
    emblem(t, 550, 512, .95, lambda: [t.flat([(-34, 32), (-26, 2), (0, -14), (28, 2), (36, 32), (16, 44), (0, 36), (-16, 44)], GOLD)]
           + [t.raw(f'<ellipse cx="{x}" cy="{y}" rx="11" ry="15" transform="rotate({x * .6} {x} {y})" fill="{GOLD}"/>') for x, y in ((-42, -8), (-18, -36), (18, -36), (44, -8))])
    rack(t, 232, 990, 84, 208, '#cf9155')
    rack(t, 868, 990, 84, 208, '#8d5a3a')
    # Le boucan.
    t.log(446, 1022, 462, 878, 12)
    t.log(666, 1022, 650, 878, 12)
    fire(t, 556, 1008, 1.15)
    t.log(426, 890, 686, 890, 11)
    for x in (506, 556, 606):
        t.form([(x - 17, 892, 1), (x + 17, 892, 1), (x + 24, 932), (x, 962), (x - 24, 932)], '#c63f28', [[(x + 3, 880, 1), (x + 4, 975, 1), (x + 40, 960, 1), (x + 40, 880, 1)]], [[(x - 14, 904), (x - 8, 904), (x - 9, 932), (x - 15, 930)]], ink=INK, w=8, **FLAT)
    t.rock(100, 900, 34)
    t.rock(1010, 890, 38)
    t.bush(70, 780, 48)
    t.bush(1034, 770, 48)
    return t


def fruit_tree(t, x, y, s, color, leaf='#4f9a2c', seed=1):
    t.push(x, y, 0, s, s)
    t.flat(jag(16, 4, 130, 34, 11, .14, seed), '#55890f')
    t.form([(-34, -190, 1), (-32, -60), (-66, 6, 1), (-18, -8), (10, 14, 1), (30, -8), (66, 2, 1), (36, -60), (38, -190, 1)], '#7a5337', [[(8, -200, 1), (10, -60), (30, 30, 1), (100, 20, 1), (80, -200, 1)]], ink=INK, w=10, cast=(0, 0), rim=6)
    balls = ((-104, -230, 82), (108, -226, 84), (0, -322, 112), (-58, -286, 92), (66, -282, 92), (0, -216, 92))
    for a, b, r in balls:
        t.raw(f'<circle cx="{a}" cy="{b}" r="{r + 9}" fill="#1d3d14"/>')
    for a, b, r in balls:
        t.raw(f'<circle cx="{a}" cy="{b}" r="{r}" fill="{mix(leaf, "#0b2a20", .4)}"/>')
    for a, b, r in balls:
        t.raw(f'<circle cx="{a - 9}" cy="{b - 16}" r="{r * .84}" fill="{leaf}"/>')
    for a, b in ((-40, -372), (-132, -262), (84, -272), (-60, -300), (30, -316)):
        t.raw(f'<ellipse cx="{a}" cy="{b}" rx="26" ry="14" fill="{mix(leaf, "#e6f77a", .45)}"/>')
    for a, b in ((-118, -210), (-62, -236), (-6, -262), (52, -228), (118, -214), (-84, -318), (4, -356), (84, -322), (-20, -184)):
        fruit(t, a, b, 23, color)
    t.pop()


def gatherers():
    t = Toon(1100, 1180, 21)
    t.meadow()
    path(t)
    dirt(t, 550, 870, 440, 180)
    fruit_tree(t, 226, 800, 1.12, MANGO, '#5aa52c', 1)
    fruit_tree(t, 874, 800, 1.12, GUAVA, '#3f8f3a', 2)
    t.flat([(330, 860), (540, 940), (800, 890), (820, 820), (400, 800)], '#8b5d33')
    hut(t, 550, 846, 166, 134, 312, 4, 6, GOLD)
    emblem(t, 548, 530, .84, lambda: [t.flat([(-4, -30, 1), (26, -62), (56, -50, 1), (30, -24)], '#a5dc4a'), fruit(t, 0, 10, 38, MANGO)])
    # Échelle sur le manguier.
    for x in (292, 356):
        t.log(x, 940, x - 32, 560, 11)
    for i in range(6):
        y = 900 - i * 58
        t.log(284 - (940 - y) * .084, y, 358 - (940 - y) * .084, y - 4, 9, '#b9814e')
    # Étal et paniers.
    for x in (742, 948):
        t.log(x, 1010, x, 930, 12)
    t.form([(706, 916, 1), (984, 916, 1), (966, 954, 1), (724, 954, 1)], WOOD, ink=INK, w=10, cast=(0, 14), rim=6)
    for i, c in enumerate((GUAVA, MANGO, PLUM, GUAVA, MANGO, PLUM)):
        fruit(t, 744 + i * 40, 902 - (i % 2) * 8, 23, c)
    basket(t, 460, 1016, 74, 92, (MANGO, GUAVA, MANGO, PLUM))
    basket(t, 612, 1046, 84, 104, (GUAVA, PLUM, MANGO, GUAVA))
    basket(t, 196, 986, 60, 76, (PLUM, PLUM, GUAVA))
    for x, y, c in ((318, 1024, MANGO), (352, 1040, GUAVA), (712, 1052, PLUM)):
        fruit(t, x, y, 18, c)
    t.bush(60, 860, 46)
    t.rock(1026, 1000, 32)
    return t


def deck(t, x, y, w):
    for i, a in enumerate((-.86, -.3, .3, .86)):
        t.line([(x + a * w - 34, y + 158), (x + a * w, y + 166), (x + a * w + 34, y + 156)], 10, '#c9f5e6')
        t.log(x + a * w, y + 148, x + a * w, y - 10, 18)
    t.form([(x - w * 1.08, y - 34, 1), (x + w * 1.08, y - 34, 1), (x + w * 1.16, y + 22, 1), (x, y + 44), (x - w * 1.16, y + 22, 1)], '#a56d42', [[(x - w * 1.3, y + 6, 1), (x, y + 24), (x + w * 1.3, y + 6, 1), (x + w * 1.3, y + 80, 1), (x - w * 1.3, y + 80, 1)]], ink=INK, w=10, cast=(0, 0), rim=5,
           inner=lambda: [t.line([(x + w * a, y - 40), (x + w * a * 1.08, y + 50)], 6, INK, .8) for a in (-.85, -.6, -.35, -.1, .15, .4, .65, .9)])


def fishers():
    t = Toon(1100, 1180, 31)
    t.meadow()
    edge = [(-20, 540, 1)] + [(x + rnd.uniform(-14, 14), 540 + math.sin(x * .009) * 30 + (rnd.uniform(4, 30) if i % 2 else -rnd.uniform(0, 14)), 1) for i, x in enumerate(range(20, 1110, 40))] + [(1130, 540, 1), (1130, 1220, 1), (-20, 1220, 1)]
    for dy, c in ((-24, '#4d7d0e'), (-8, '#a9793a'), (12, '#e6c56b')):
        t.flat([(x, y + dy, 1) for x, y, _ in edge], c)
    t.flat([(x, y + 56) for x, y, _ in edge], '#9fe6d6')
    t.flat([(x, y + 72) for x, y, _ in edge], '#2bb3bd')
    t.flat([(-20, 960), (260, 930), (560, 976), (840, 930), (1130, 964, 1), (1130, 1220, 1), (-20, 1220, 1)], '#1b8fa6')
    for x, y, s in ((90, 780, 36), (1010, 760, 34), (130, 1120, 44), (930, 1130, 48), (520, 1140, 40), (60, 960, 30)):
        wave(t, x, y, s)
    t.flat([(360, 890), (600, 940), (960, 880), (900, 830), (420, 830)], '#14788f')
    # Passerelle vers la plage.
    for i in range(5):
        t.form([(226 - i * 4, 622 + i * 26, 1), (348 + i * 2, 620 + i * 26, 1), (352 + i * 2, 644 + i * 26, 1), (222 - i * 4, 646 + i * 26, 1)], WOOD if i % 2 else '#a56d42', ink=INK, w=8, cast=(0, 9), rim=0)
    deck(t, 300, 800, 158)
    hut(t, 300, 772, 108, 100, 184, 3, 5, GOLD, .1)
    deck(t, 660, 850, 270)
    hut(t, 660, 806, 192, 142, 340, 4, 6, JADE)
    emblem(t, 658, 502, .95, lambda: fish(t, 2, 2, .74, -14, GOLD))
    # Séchoir.
    t.log(92, 1080, 104, 900, 13)
    t.log(330, 1090, 318, 906, 13)
    t.log(70, 914, 352, 918, 12)
    for x, c in ((140, '#3fb4c9'), (212, '#f07b3c'), (284, '#3fb4c9')):
        t.line([(x, 922), (x, 948)], 7, INK)
        fish(t, x, 996, .82, 90, c)
    wave(t, 92, 1090, 34)
    wave(t, 330, 1100, 34)
    # Filet.
    t.log(860, 1100, 868, 900, 13)
    t.log(1052, 1080, 1040, 890, 13)
    net = [(872, 916), (956, 962), (1038, 906), (1046, 1010), (1010, 1052), (956, 1072), (900, 1060), (866, 1024)]
    t.form(net, '#2592a3', ink=INK, w=7, **FLAT, inner=lambda: [t.line([(800 + i * 34, 890), (900 + i * 34, 1090)], 6, BONE) or t.line([(1120 - i * 34, 890), (1020 - i * 34, 1090)], 6, BONE) for i in range(10)])
    for x, y in ((868, 1030), (906, 1064), (956, 1076), (1008, 1056), (1046, 1014)):
        fruit(t, x, y, 14, RED)
    wave(t, 860, 1110, 32)
    wave(t, 1052, 1090, 32)
    canoe(t, 590, 1086, .92, GOLD)
    return t


if __name__ == '__main__':
    for name, draw in (('camp-chasseurs', hunters), ('camp-cueilleurs', gatherers), ('village-peche', fishers)):
        (Path(__file__).parent / f'{name}.svg').write_text(draw().svg())
