"""Pirogues et personnages."""
from buildings import *


def head(a, x, y, r, brow=0, smile=1, fringe=True, paint=JADE):
    """Tête de trois quarts, cheveux droits et peinture de fête sur les joues."""
    a.cel(f'M{x - r * 1.08} {y - r * .25}Q{x - r * 1.05} {y - r * 1.2} {x} {y - r * 1.18}Q{x + r * 1.05} {y - r * 1.2} {x + r * 1.08} {y - r * .2}L{x + r * 1.14} {y + r * .85}Q{x} {y + r * 1.15} {x - r * 1.14} {y + r * .85}Z', HAIR, '#170f12', HAIR_L, (6, 4), 6)
    d = f'M{x - r * .86} {y - r * .4}Q{x - r * .95} {y + r * .5} {x - r * .4} {y + r * .85}Q{x} {y + r * 1.06} {x + r * .4} {y + r * .85}Q{x + r * .95} {y + r * .5} {x + r * .86} {y - r * .4}Q{x} {y - r * .95} {x - r * .86} {y - r * .4}Z'

    def cheeks():
        for side in (-1, 1):
            a.line(f'M{x + side * r * .42} {y + r * .3}L{x + side * r * .84} {y + r * .2}', paint, r * .11)
            a.line(f'M{x + side * r * .42} {y + r * .48}L{x + side * r * .8} {y + r * .4}', CREAM_L, r * .08)
    a.cel(d, SKIN, SKIN_D, SKIN_L, (r * .16, r * .06), 5.5, cheeks)
    if fringe:
        a.cel(f'M{x - r * .95} {y - r * .28}Q{x - r * .9} {y - r * 1.12} {x} {y - r * 1.12}Q{x + r * .9} {y - r * 1.12} {x + r * .95} {y - r * .28}Q{x + r * .5} {y - r * .4} {x} {y - r * .36}Q{x - r * .5} {y - r * .4} {x - r * .95} {y - r * .28}Z', HAIR, '#170f12', HAIR_L, (4, 5), 5)
    for side in (-1, 1):
        ex = x + side * r * .36
        a.raw(f'<ellipse cx="{ex}" cy="{y + r * .05}" rx="{r * .13}" ry="{r * .18}" fill="{INK}"/><circle cx="{ex - r * .04}" cy="{y - r * .02}" r="{r * .055}" fill="#fff"/>')
        a.line(f'M{ex - r * .18} {y - r * .23 + side * -brow}L{ex + r * .18} {y - r * .23 + side * brow}', INK, r * .09)
    a.line(f'M{x - r * .05} {y + r * .16}q{-r * .1} {r * .2} {r * .1} {r * .2}', SKIN_D, r * .08)
    a.line(f'M{x - r * .22} {y + r * .62}Q{x} {y + r * (.62 + .17 * smile)} {x + r * .22} {y + r * .62}', INK, r * .085)


def legs(a, x, y, s, step=0):
    for side in (-1, 1):
        fx = x + side * s * .34 + step * side * s * .22
        a.limb(f'M{x + side * s * .24} {y - s * 1.0}Q{x + side * s * .4} {y - s * .5} {fx} {y - s * .1}', SKIN, SKIN_D, SKIN_L, s * .28, 5.5)
        a.limb(f'M{fx - s * .02} {y - s * .02}L{fx + side * s * .2} {y + s * .03}', SKIN, SKIN_D, SKIN_L, s * .2, 5)
        a.line(f'M{fx - s * .13} {y - s * .3}L{fx + s * .15} {y - s * .28}', INK, s * .17)
        a.line(f'M{fx - s * .12} {y - s * .3}L{fx + s * .14} {y - s * .28}', CREAM, s * .09)


def skirt(a, x, y, s, tones=(CREAM, CREAM_D, CREAM_L)):
    d = f'M{x - s * .46} {y - s * 1.35}L{x + s * .46} {y - s * 1.35}L{x + s * .62} {y - s * .66}Q{x} {y - s * .5} {x - s * .62} {y - s * .66}Z'

    def trim():
        a.line(f'M{x - s * .7} {y - s * .82}Q{x} {y - s * .66} {x + s * .7} {y - s * .82}', JADE, s * .13)
        a.line('M' + 'L'.join(f'{x - s * .65 + s * 1.3 * i / 12:.1f} {y - s * (.79 - .07 * math.sin(math.pi * i / 12)) + (3 if i % 2 else -3):.1f}' for i in range(13)), CREAM_L, 3)
        a.line(f'M{x - s * .2} {y - s * 1.3}L{x - s * .24} {y - s * .9}M{x + s * .16} {y - s * 1.3}L{x + s * .2} {y - s * .9}', tones[1], 3.5, .7)
    a.cel(d, *tones, (s * .14, s * .05), 5.5, trim)
    a.limb(f'M{x - s * .45} {y - s * 1.36}Q{x} {y - s * 1.28} {x + s * .45} {y - s * 1.36}', CORAL, CORAL_D, CORAL_L, s * .13, 4.5)


def torso(a, x, y, s):
    a.cel(f'M{x - s * .56} {y - s * 2.3}Q{x} {y - s * 2.46} {x + s * .56} {y - s * 2.3}Q{x + s * .6} {y - s * 1.8} {x + s * .44} {y - s * 1.32}L{x - s * .44} {y - s * 1.32}Q{x - s * .6} {y - s * 1.8} {x - s * .56} {y - s * 2.3}Z', SKIN, SKIN_D, SKIN_L, (s * .16, s * .05), 5.5)


def necklace(a, x, y, s):
    for i in range(9):
        t = math.pi * (i + .5) / 9
        a.ball(x - math.cos(t) * s * .38, y - s * 2.32 + math.sin(t) * s * .3, s * .065, *((SUN, SUN_D, SUN_L) if i % 2 else (JADE, JADE_D, JADE_L)))


def person(a, x, y, s, paddle=None):
    """Pagayeur assis, vu par-dessus le bord."""
    torso(a, x, y, s)
    necklace(a, x, y, s)
    if paddle:
        px = x + paddle * s * 1.05
        a.limb(f'M{px - paddle * s * .5} {y - s * 2.75}L{px + paddle * s * .25} {y - s * .1}', WOOD, WOOD_D, WOOD_L, s * .13, 4.5)
        a.cel(f'M{px + paddle * s * .1} {y - s * .35}Q{px + paddle * s * .5} {y - s * .1} {px + paddle * s * .5} {y + s * .55}Q{px + paddle * s * .1} {y + s * .55} {px - paddle * s * .02} {y - s * .2}Z', SUN, SUN_D, SUN_L, (4, 5), 5)
        a.limb(f'M{x + paddle * s * .5} {y - s * 2.15}Q{x + paddle * s * 1.0} {y - s * 1.9} {px - paddle * s * .1} {y - s * 1.4}', SKIN, SKIN_D, SKIN_L, s * .24, 5)
        a.limb(f'M{x - paddle * s * .5} {y - s * 2.15}Q{x} {y - s * 1.75} {px - paddle * s * .42} {y - s * 2.35}', SKIN, SKIN_D, SKIN_L, s * .24, 5)
    head(a, x, y - s * 2.95, s * .6)


def outrigger():
    a = Art(41)
    a.water(500, 640, 470, 165)
    a.log(485, 610, 480, 120, 17)
    # Voile en pince de crabe, tressée.
    sail = 'M470 470Q250 330 205 95Q400 130 478 215Q600 120 810 75Q770 330 505 470Q488 452 470 470Z'

    def weave():
        for i in range(14):
            a.line(f'M{180 + i * 48} 60Q{420 + i * 10} 300 488 480', CREAM_D, 4, .45)
        for i in range(8):
            a.line(f'M190 {110 + i * 52}Q490 {250 + i * 40} 820 {90 + i * 52}', CREAM_D, 3.5, .4, '14 9')
        a.line('M205 95Q400 130 478 215Q600 120 810 75', JADE, 62, .95)
        a.line('M236 190Q400 225 480 300Q600 215 784 178', CORAL, 16)
        sun(a, 390, 300, 25, SUN)
    a.cel(sail, CREAM, CREAM_D, CREAM_L, (16, 14), 7, weave)
    a.limb('M482 480Q250 330 200 88', WOOD, WOOD_D, WOOD_L, 13, 5)
    a.limb('M490 480Q770 340 815 68', WOOD, WOOD_D, WOOD_L, 13, 5)
    a.lash(486, 472, 18)
    for k, t in ((-26, (CORAL, CORAL_D, CORAL_L)), (0, (JADE, JADE_D, JADE_L)), (26, (SUN, SUN_D, SUN_L))):
        a.feather(480, 122, k, 62, t)
    person(a, 235, 640, 44, -1)
    # La cargaison.
    a.basket(355, 598, 42, 50, (MANGO, GUAVA, MANGO))
    a.cel('M560 600L566 528L680 522L690 600Z', WOOD, WOOD_D, WOOD_L, (10, 8), 6, lambda: a.line('M560 552L690 548M560 576L690 574M600 520L598 604M645 520L648 604', WOOD_D, 5))
    a.cel('M585 526Q590 474 630 478Q672 474 672 522Q630 536 585 526Z', JADE, JADE_D, JADE_L, (9, 6), 5.5, lambda: a.line('M584 508Q630 520 674 504', CREAM_L, 5))
    person(a, 755, 640, 44, 1)
    a.group(500, 630)
    hull(a, 390, 62)
    a.end()
    # Le balancier passe devant.
    a.limb('M345 610Q340 690 300 742', WOOD, WOOD_D, WOOD_L, 14, 5)
    a.limb('M650 610Q660 690 690 742', WOOD, WOOD_D, WOOD_L, 14, 5)
    a.limb('M170 738Q215 756 300 754L700 754Q790 756 832 730', '#b5764a', '#6f4128', '#e2ab72', 34, 6)
    a.lash(302, 744, 17)
    a.lash(690, 744, 17)
    a.foam(240, 782, 80)
    a.foam(740, 782, 80)
    a.foam(500, 716, 60)
    return a


def fishing_canoe():
    a = Art(51)
    a.water(500, 610, 455, 175)
    s = 74
    legs(a, 560, 610, s)
    skirt(a, 560, 610, s)
    torso(a, 560, 610, s)
    necklace(a, 560, 610, s)
    # Il lève son filet.
    net = 'M610 285Q770 250 850 360Q880 470 800 545Q745 470 700 440Q640 400 610 285Z'
    a.cel(net, '#f3e6c4', '#cdb27c', '#fffbe9', (6, 6), 5, lambda: [a.line(f'M{590 + i * 34} 250Q{660 + i * 30} 420 {720 + i * 26} 580M{880 - i * 6} {240 + i * 40}Q740 {330 + i * 34} 580 {270 + i * 44}', '#a8864f', 3.5, .8) for i in range(9)])
    for i, (x, y) in enumerate(((850, 372), (868, 430), (848, 492), (806, 540), (760, 498), (706, 446))):
        a.ball(x, y, 9, CORAL, CORAL_D, CORAL_L)
    a.fish(772, 372, .95, 28)
    a.fish(800, 446, .85, -30, (SUN, SUN_D, SUN_L))
    a.limb('M598 442Q650 400 626 306', SKIN, SKIN_D, SKIN_L, 19, 5.5)
    a.limb('M522 442Q470 470 500 520', SKIN, SKIN_D, SKIN_L, 19, 5.5)
    a.cel('M438 366Q560 300 682 366Q620 392 560 390Q500 392 438 366Z', STRAW, STRAW_D, STRAW_L, (6, 6), 5)
    head(a, 560, 398, 45, fringe=True)
    a.cel('M438 362Q500 340 524 300Q560 280 596 300Q620 340 682 362Q560 392 438 362Z', STRAW, STRAW_D, STRAW_L, (12, 5), 6, lambda: a.line('M516 330Q560 348 606 330', JADE, 12))
    a.basket(345, 612, 52, 62, ())
    for x, y, r, t in ((318, 540, -65, (SEA, SEA_D, SEA_L)), (352, 530, -100, (CORAL, CORAL_D, CORAL_L)), (380, 544, -120, (SEA, SEA_D, SEA_L))):
        a.fish(x, y, .95, r, t)
    a.basket(345, 612, 52, 62, ())
    a.group(480, 632)
    hull(a, 330, 56, CORAL)
    a.end()
    a.limb('M690 560Q760 600 792 690', WOOD, WOOD_D, WOOD_L, 11, 4.5)
    a.cel('M776 672Q820 690 818 744Q776 738 770 690Z', SUN, SUN_D, SUN_L, (5, 5), 5)
    a.foam(330, 700, 80)
    a.foam(620, 704, 90)
    a.fish(200, 730, .9, -35)
    a.foam(196, 756, 32)
    return a


def monkey(a, x, y, s, flip=False, sack=False):
    """Ouistiti : grands yeux, touffes blanches aux oreilles, queue annelée."""
    F = ('#a98a6c', '#63493a', '#dcc3a0')
    a.group(x, y, s, flip)
    tail = 'M-30 -22Q-110 -10 -108 -92Q-104 -150 -58 -138Q-30 -126 -50 -104'
    a.limb(tail, '#b99b7c', '#63493a', '#e8d2b0', 19, 5)
    a.line(tail, '#4a3329', 17, 1, '1 32')
    for side in (-1, 1):
        a.limb(f'M{side * 16} -24Q{side * 34} -14 {side * 26} 2L{side * 38} 4', *F, 13, 4.5)
    a.cel('M-28 -14Q-36 -76 0 -80Q36 -76 28 -14Q0 0 -28 -14Z', *F, (8, 4), 5, lambda: a.raw('<ellipse cx="2" cy="-34" rx="15" ry="22" fill="#f2e2c2"/>'))
    if sack:
        a.group(-34, -8)
        a.limb('M12 -58Q-14 -84 -30 -116', *F, 12, 4.5)
        a.cel('M-34 -118Q-92 -120 -92 -168Q-90 -206 -46 -204Q-4 -204 -4 -164Q-6 -124 -34 -118Z', CREAM, CREAM_D, CREAM_L, (11, 8), 5.5, lambda: sun(a, -48, -162, 12, SUN))
        for i, t in enumerate(((SUN, SUN_D, SUN_L), (SUN, SUN_D, SUN_L), (CORAL, CORAL_D, CORAL_L))):
            a.ball(-72 + i * 24, -206 - (i == 1) * 8, 11, *t)
        a.end()
        a.limb('M20 -62Q52 -50 58 -74', *F, 12, 4.5)
    else:
        a.limb('M-20 -62Q-46 -46 -34 -26', *F, 12, 4.5)
        a.limb('M20 -62Q50 -72 48 -100', *F, 12, 4.5)
    for side in (-1, 1):
        for k in (-34, 0, 34):
            a.feather(side * 34, -112, side * 78 + k, 38, ('#fbf4e2', '#c9b796', '#ffffff'), .3, 4)
    a.cel('M-42 -108Q-44 -150 0 -152Q44 -150 42 -108Q38 -74 0 -72Q-38 -74 -42 -108Z', *F, (8, 6), 5.5,
          lambda: a.raw('<path d="M-30 -104Q-26 -132 0 -118Q26 -132 30 -104Q24 -80 0 -78Q-24 -80 -30 -104Z" fill="#f6dfb8"/><path d="M-10 -154L0 -122L10 -154Z" fill="#fbf4e2"/>'))
    for side in (-1, 1):
        a.raw(f'<circle cx="{side * 16}" cy="-107" r="10.5" fill="{INK}"/><circle cx="{side * 16}" cy="-107" r="8" fill="#c9691d"/><circle cx="{side * 16}" cy="-107" r="5.4" fill="{INK}"/><circle cx="{side * 16 - 3}" cy="-111" r="2.8" fill="#fff"/>')
    a.raw(f'<ellipse cx="0" cy="-95" rx="5" ry="3.6" fill="{INK}"/>')
    a.line('M-9 -87Q0 -80 9 -87', INK, 3.6)
    a.end()


def trainer():
    a = Art(61)
    a.ground(500, 730, 400, 88)
    x, y, s = 430, 730, 128
    a.limb(f'M{x + 180} {y - 6}L{x + 150} {y - 400}', WOOD, WOOD_D, WOOD_L, 17, 5.5)
    legs(a, x, y, s)
    torso(a, x, y, s)
    skirt(a, x, y, s, (JADE, JADE_D, JADE_L))
    # Bandoulière et gourde de friandises.
    a.line(f'M{x + 62} {y - 296}L{x - 66} {y - 180}', INK, 25)
    a.line(f'M{x + 62} {y - 296}L{x - 66} {y - 180}', WOOD_L, 14)
    a.cel(f'M{x - 98} {y - 194}Q{x - 116} {y - 118} {x - 66} {y - 112}Q{x - 22} {y - 116} {x - 36} {y - 194}Q{x - 66} {y - 178} {x - 98} {y - 194}Z', STRAW, STRAW_D, STRAW_L, (11, 6), 5.5, lambda: a.line(f'M{x - 110} {y - 156}Q{x - 66} {y - 142} {x - 28} {y - 156}', CORAL, 10))
    a.ball(x - 82, y - 200, 13, *MANGO)
    a.ball(x - 56, y - 202, 13, *GUAVA)
    necklace(a, x, y, s)
    a.limb(f'M{x + 68} {y - 278}Q{x + 128} {y - 250} {x + 164} {y - 224}', SKIN, SKIN_D, SKIN_L, 32, 6)
    a.ball(x + 167, y - 222, 18, SKIN, SKIN_D, SKIN_L)
    a.limb(f'M{x - 68} {y - 278}Q{x - 150} {y - 262} {x - 178} {y - 322}', SKIN, SKIN_D, SKIN_L, 32, 6)
    head(a, x, y - 392, 84, 0, 1.1)
    a.limb(f'M{x - 84} {y - 430}Q{x} {y - 462} {x + 84} {y - 430}', CORAL, CORAL_D, CORAL_L, 17, 5)
    a.feather(x + 56, y - 440, 24, 92, (JADE, JADE_D, JADE_L))
    a.feather(x + 40, y - 444, 2, 78, (SUN, SUN_D, SUN_L))
    monkey(a, x - 188, y - 318, .92)
    monkey(a, 745, 762, 1.12, False, True)
    for k, (dx, dy) in enumerate(((868, 778), (900, 760), (838, 800))):
        a.ball(dx, dy, 9, SUN, SUN_D, SUN_L)
    return a


ARA = [(CORAL, CORAL_D, CORAL_L), (SUN, SUN_D, SUN_L), ('#2f8fd0', '#1b4f8f', '#8fd3f5')]
AMAZON = [('#56b947', '#23713a', '#b4ec76'), (SUN, SUN_D, SUN_L), (CORAL, CORAL_D, CORAL_L)]


def cloak(a, x, y, w0, w1, h, rows, tones):
    """Rangs de plumes qui se recouvrent, du bas vers le haut."""
    for row in reversed(range(rows)):
        t = row / max(rows - 1, 1)
        w, yy = w0 + (w1 - w0) * t, y + h * t
        n = 5 + row
        for i in range(n):
            u = -1 + 2 * i / (n - 1)
            a.feather(x + u * w, yy - abs(u) ** 2 * 12, 180 - u * 26, 74, tones[row % len(tones)], .27, 4.5)


def warrior(tones=ARA, seed=71):
    a = Art(seed)
    a.ground(500, 750, 330, 80)
    x, y, s = 490, 750, 126
    main, second, third = tones
    for k in range(-3, 4):
        a.feather(x + k * 14, y - 170, 180 + k * 17, 150 - abs(k) * 8, tones[abs(k) % 3], .17)
    legs(a, x, y, s, .3)
    torso(a, x, y, s)
    skirt(a, x, y, s, second)
    # Ailes de plumes sur les bras.
    a.limb(f'M{x + 66} {y - 280}Q{x + 150} {y - 262} {x + 178} {y - 330}', SKIN, SKIN_D, SKIN_L, 30, 6)
    a.limb(f'M{x - 66} {y - 280}Q{x - 140} {y - 240} {x - 168} {y - 196}', SKIN, SKIN_D, SKIN_L, 30, 6)
    for i in range(5):
        a.feather(x + 70 + i * 22, y - 268 + i * -2, 158 - i * 9, 92 - i * 5, tones[(i + 1) % 3 if i > 2 else 0 if i < 2 else 1], .24)
        a.feather(x - 70 - i * 18, y - 268 + i * 13, 196 + i * 7, 88 - i * 5, tones[(i + 1) % 3 if i > 2 else 0 if i < 2 else 1], .24)
    cloak(a, x, y - 300, 52, 66, 84, 3, tones)
    necklace(a, x, y + 8, s)
    # Massue de bois.
    a.group(x + 182, y - 334)
    a.raw('<g transform="rotate(16)">')
    a.cel('M-9 52L-13 -60Q-40 -120 -26 -176Q0 -200 26 -176Q40 -120 13 -60L9 52Q0 60 -9 52Z', WOOD, WOOD_D, WOOD_L, (10, 4), 6, lambda: a.line('M-34 -140L-12 -152L10 -140L34 -152M-34 -118L-12 -130L10 -118L34 -130', CREAM_L, 6))
    a.lash(0, 6, 12)
    a.raw('</g>')
    a.end()
    a.ball(x + 180, y - 332, 18, SKIN, SKIN_D, SKIN_L)
    # Bouclier d'écorce.
    sx, sy = x - 176, y - 176
    a.cel(blob(sx, sy, 78, 92, 14, .02), STRAW, STRAW_D, STRAW_L, (13, 12), 7, lambda: [a.raw(f'<ellipse cx="{sx}" cy="{sy}" rx="{60 - k * 19}" ry="{72 - k * 22}" fill="none" stroke="{c}" stroke-width="10"/>') for k, c in enumerate((JADE, CORAL, SUN_L))])
    for k in (-1, 0, 1):
        a.feather(sx + k * 26, sy + 84, 180 - k * 14, 58, tones[k + 1], .24)
    # Capuche en tête de perroquet : le visage est sous le bec.
    hx, hy, r = x, y - 398, 82
    for k in range(-2, 3):
        a.feather(hx + k * 13, hy - 78, k * 19, 104 - abs(k) * 12, tones[abs(k) % 3], .2)
    head(a, hx, hy + 8, r, -8, .5, False)
    hood = f'M{hx - r * 1.22} {hy + r * .72}Q{hx - r * 1.5} {hy - r * 1.3} {hx} {hy - r * 1.42}Q{hx + r * 1.5} {hy - r * 1.3} {hx + r * 1.22} {hy + r * .72}Q{hx + r * .82} {hy + r * .5} {hx + r * .86} {hy - r * .22}Q{hx} {hy - r * .62} {hx - r * .86} {hy - r * .22}Q{hx - r * .82} {hy + r * .5} {hx - r * 1.22} {hy + r * .72}Z'
    a.cel(hood, *main, (12, 9), 6.5, lambda: [a.line(f'M{hx + dx} {hy + dy}q9 12 18 0', main[1], 5, .8) for dx, dy in ((-100, -30), (-96, 8), (-78, -70), (70, -70), (84, -26), (80, 12), (-40, -100), (30, -100))])
    for side in (-1, 1):
        ex, ey = hx + side * 50, hy - 62
        a.raw(f'<ellipse cx="{ex}" cy="{ey}" rx="23" ry="25" fill="#fff8e6" stroke="{INK}" stroke-width="5"/><circle cx="{ex}" cy="{ey}" r="11" fill="{SUN}"/><circle cx="{ex}" cy="{ey}" r="7" fill="{INK}"/><circle cx="{ex - 3}" cy="{ey - 4}" r="3" fill="#fff"/>')
    a.cel(f'M{hx - 27} {hy - 82}Q{hx} {hy - 104} {hx + 27} {hy - 82}Q{hx + 32} {hy - 38} {hx + 2} {hy - 4}Q{hx - 32} {hy - 38} {hx - 27} {hy - 82}Z', '#4a4550', '#241f2a', '#9b95a3', (8, 6), 5.5)
    return a


def happiness():
    """Icône de la ressource : un soleil souriant dans une fleur."""
    a = Art(81)
    for i in range(8):
        a.feather(500, 430, i * 45 + 22, 250, (CORAL, CORAL_D, CORAL_L) if i % 2 else (JADE, JADE_D, JADE_L), .34, 9)
    a.raw(f'<circle cx="500" cy="430" r="142" fill="{SUN_D}" stroke="{INK}" stroke-width="14"/><circle cx="490" cy="420" r="124" fill="{SUN}"/><ellipse cx="450" cy="358" rx="46" ry="28" fill="{SUN_L}"/>')
    a.line('M430 420q18 -26 36 0M534 420q18 -26 36 0', INK, 13)
    a.line('M442 462Q500 530 558 462', INK, 14)
    a.raw(f'<circle cx="424" cy="462" r="17" fill="{CORAL}" opacity=".6"/><circle cx="576" cy="462" r="17" fill="{CORAL}" opacity=".6"/>')
    return a


SUBJECTS = {
    'el-pueblo': pueblo, 'camp-chasseurs': hunters, 'camp-cueilleurs': orchard, 'village-peche': fishers,
    'pirogue-balancier': outrigger, 'pirogue-peche': fishing_canoe,
    'dresseur-ouistiti': trainer, 'guerrier-perroquet-a': warrior,
    'guerrier-perroquet-b': lambda: warrior(AMAZON, 72), 'bonheur': happiness,
}

if __name__ == '__main__':
    folder = Path(__file__).parent / 'svg'
    folder.mkdir(exist_ok=True)
    for name in sys.argv[1:] or SUBJECTS:
        (folder / f'{name}.svg').write_text(SUBJECTS[name]().svg())
