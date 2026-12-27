"""Bâtiments : le village, les chasseurs, les cueilleurs et les pêcheurs."""
from draw import *

MANGO = ('#ffb03a', '#d0621f', '#ffe9a0')
GUAVA = ('#ee5a4c', '#a12a30', '#ffc0a0')
PLUM = ('#a24f9a', '#5d2763', '#e3a3d6')


def stage(a, x0, y0, x1, y1, w):
    """Ponton de rondins, du rivage vers le large."""
    n = 9
    for i in (0, 3, 6, 9):
        t = i / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        for side in (-1, 1):
            a.log(x + side * w * .92, y + 4, x + side * w * .92, y + 50, 15)
            a.foam(x + side * w * .92, y + 54, 17)
    for i in range(n + 1):
        t = i / n
        x, y = x0 + (x1 - x0) * t, y0 + (y1 - y0) * t
        a.limb(f'M{x - w} {y + rnd.uniform(-3, 3)}L{x + w} {y + rnd.uniform(-3, 3)}', *rnd.choice([(WOOD, WOOD_D, WOOD_L), ('#b5764a', '#6f4128', '#e2ab72')]), 19, 4.5)


def banner(a, x, y, h):
    a.log(x, y, x, y - h, 11)
    a.cel(f'M{x + 5} {y - h + 8}L{x + 62} {y - h + 14}L{x + 56} {y - h + 100}L{x + 34} {y - h + 82}L{x + 8} {y - h + 104}Z', JADE, JADE_D, JADE_L, (9, 6), 5,
          lambda: sun(a, x + 33, y - h + 46, 13))
    for k, t in ((-24, (CORAL, CORAL_D, CORAL_L)), (24, (SUN, SUN_D, SUN_L)), (0, (JADE, JADE_D, JADE_L))):
        a.feather(x, y - h + 4, k, 44, t)


def sun(a, x, y, r, color=SUN_L):
    for i in range(8):
        t = math.tau * i / 8
        a.line(f'M{x + math.cos(t) * r * 1.35} {y + math.sin(t) * r * 1.35}L{x + math.cos(t) * r * 1.85} {y + math.sin(t) * r * 1.85}', color, r * .32)
    a.raw(f'<circle cx="{x}" cy="{y}" r="{r}" fill="{color}"/><circle cx="{x}" cy="{y}" r="{r * .45}" fill="{CORAL}"/>')


def pueblo():
    a = Art(3)
    a.water(450, 640, 420, 190)
    a.ground(500, 455, 430, 215)
    a.flat(blob(520, 540, 250, 90), '#e2bd7a', .9)
    a.palm(150, 420, 225, -16, 1.0)
    a.palm(858, 420, 240, 14, 1.05)
    a.hut(250, 435, 82, 74, 1.3, CORAL, .12, 4, (JADE, JADE_D, JADE_L))
    a.hut(755, 440, 84, 74, 1.3, SUN_D, -.12, 4, (JADE, JADE_D, JADE_L))
    a.hut(500, 470, 140, 104, 1.4, JADE, 0, 6)
    sun(a, 500, 338, 17)
    banner(a, 672, 575, 170)
    a.fire(520, 592, 25)
    a.pot(380, 585, 28)
    a.pot(335, 602, 21, (JADE, JADE_D, JADE_L))
    a.basket(765, 590, 36, 38, (MANGO, GUAVA, MANGO))
    a.bush(862, 540, 58)
    a.bush(130, 560, 54)
    stage(a, 330, 625, 300, 742, 46)
    a.group(560, 742, .5)
    hull(a, 260)
    a.end()
    return a


def hull(a, w, low=46, band=JADE):
    """Coque creusée dans un tronc, aux bouts relevés, centrée sur sa ligne d'eau."""
    d = f'M{-w} {-low * 1.75}Q{-w * .82} {-low * .55} {-w * .5} {-low * .5}L{w * .5} {-low * .5}Q{w * .82} {-low * .55} {w} {-low * 1.75}Q{w * .98} {low * .5} {w * .55} {low * .8}Q0 {low * 1.15} {-w * .55} {low * .8}Q{-w * .98} {low * .5} {-w} {-low * 1.75}Z'

    def deco():
        a.line(f'M{-w} {-low * .75}Q{-w * .75} {-low * .05} {-w * .5} {-low * .06}L{w * .5} {-low * .06}Q{w * .75} {-low * .05} {w} {-low * .75}', band, 19)
        n = int(w / 13)
        a.line('M' + 'L'.join(f'{-w * .62 + w * 1.24 * i / n:.1f} {-low * .06 + (6 if i % 2 else -6):.1f}' for i in range(n + 1)), CREAM_L, 4)
        for y in (.3, .6):
            a.line(f'M{-w * .7} {low * y}Q0 {low * (y + .3)} {w * .6} {low * y}', WOOD_D, 4, .6)
    a.cel(d, WOOD, WOOD_D, WOOD_L, (8, 16), 7, deco)


def hide(a, x, y, w, h, tones):
    """Une peau tendue sur son cadre."""
    a.log(x - w, y, x - w, y - h * 1.12, 11)
    a.log(x + w, y, x + w, y - h * 1.12, 11)
    a.log(x - w * 1.15, y - h, x + w * 1.15, y - h, 11)
    t, b = y - h * .88, y - h * .14
    d = f'M{x - w * .62} {t}Q{x} {t + 14} {x + w * .62} {t}L{x + w * .5} {t + h * .22}Q{x + w * .42} {t + h * .4} {x + w * .7} {b}Q{x + w * .3} {b - 10} {x} {b + 10}Q{x - w * .3} {b - 10} {x - w * .7} {b}Q{x - w * .42} {t + h * .4} {x - w * .5} {t + h * .22}Z'
    a.cel(d, *tones, (9, 6), 5)
    for sx, yy in ((-1, t), (1, t), (-1, b), (1, b)):
        a.line(f'M{x + sx * w * .6} {yy}L{x + sx * w} {yy - 8}', INK, 4)
    a.line(f'M{x - w * .25} {t + h * .3}q{w * .25} 14 {w * .5} 0M{x - w * .2} {t + h * .45}q{w * .2} 12 {w * .4} 0', tones[1], 4, .8)


def shelter(a, x, y, s, flip=False):
    """Abri incliné de palmes, ouvert devant."""
    a.group(x, y, s, flip)
    a.raw('<ellipse cx="20" cy="8" rx="165" ry="36" fill="#1d3a22" opacity=".35"/>')
    a.flat('M-120 0L-96 -120L90 -170L130 0Z', '#4a2a22')
    a.line('M-120 0L-96 -120L90 -170L130 0Z', INK, 6)
    a.cel('M-70 2Q-60 -26 0 -24L74 -26Q96 -22 92 4Q10 18 -70 2Z', CORAL, CORAL_D, CORAL_L, (6, 8), 5, lambda: a.line('M-40 -26L-34 10M10 -26L14 12M58 -26L62 8', CREAM_L, 6))
    a.log(-122, 6, -100, -140, 15)
    a.log(118, 10, 96, -178, 15)
    for row in range(4):
        y0 = -262 + row * 42
        x0, x1 = -66 - row * 24, 162 - row * 12
        for i in range(8):
            t = i / 7
            px, py = x0 + (x1 - x0) * t, y0 + 34 - t * 26
            a.cel(f'M{px - 22} {py - 8}Q{px - 32} {py + 40} {px - 18 + rnd.uniform(-4, 4)} {py + 66 + rnd.uniform(-6, 8)}Q{px + 18} {py + 42} {px + 24} {py - 10}Z', *((LEAF, LEAF_D, LEAF_L) if (i + row) % 4 else (STRAW, STRAW_D, STRAW_L)), (7, 6), 4.5, lambda: a.line(f'M{px} {py - 4}L{px - 10} {py + 54}', LEAF_L, 3, .7))
    a.log(-98, -228, 188, -266, 13)
    a.end()


def hunters():
    a = Art(11)
    a.ground(500, 500, 440, 240, '#7db04a', '#3f7a3b')
    a.flat(blob(520, 570, 260, 95), '#d9b072', .9)
    a.tree(150, 420, 95, 90)
    a.tree(870, 430, 105, 95, tones=('#4d9850', '#235a3c', '#90ce69'))
    a.tree(720, 330, 80, 70)
    shelter(a, 375, 505, 1.12)
    shelter(a, 700, 480, .86, True)
    hide(a, 215, 655, 62, 150, ('#c98a4b', '#7d4a28', '#f0c284'))
    hide(a, 800, 650, 66, 158, ('#8b5a3c', '#4e2d20', '#c08a62'))
    a.fire(515, 640, 32)
    a.log(445, 652, 458, 540, 10)
    a.log(588, 652, 575, 540, 10)
    a.log(440, 548, 594, 548, 9)
    for x in (486, 520, 552):
        a.cel(f'M{x - 11} {552}Q{x - 15} {586} {x} {592}Q{x + 15} {586} {x + 11} {552}Z', CORAL, CORAL_D, CORAL_L, (5, 4), 4)
    a.spear(640, 700, 668, 520)
    a.spear(672, 704, 676, 512)
    a.spear(704, 700, 684, 522)
    a.lash(675, 590, 20)
    a.basket(335, 715, 40, 40, ())
    a.cel('M305 676Q335 640 366 676Q336 692 305 676Z', '#8b5a3c', '#4e2d20', '#c08a62', (5, 5), 5)
    a.bush(905, 600, 56)
    a.bush(110, 575, 58)
    return a


def orchard():
    a = Art(21)
    a.ground(500, 490, 455, 250, '#a5cf55', '#5f9a3f', '#dcee86')
    a.flat(blob(500, 600, 200, 70), '#e2bd7a', .9)
    a.hut(500, 405, 88, 74, 1.25, SUN_D, 0, 4, (JADE, JADE_D, JADE_L))
    a.tree(245, 430, 112, 88, MANGO, count=10)
    a.tree(765, 425, 116, 92, GUAVA, ('#4d9850', '#235a3c', '#90ce69'), 11)
    a.tree(120, 590, 88, 66, PLUM, ('#7cb53a', '#3b7034', '#c6e566'), 9)
    a.tree(880, 600, 92, 70, MANGO, count=9)
    # Échelle de bambou contre le grand arbre.
    a.log(300, 575, 268, 330, 11)
    a.log(348, 570, 306, 330, 11)
    for i in range(6):
        t = .1 + i * .15
        a.log(300 - 32 * t, 575 - 245 * t, 348 - 42 * t, 570 - 240 * t, 8)
    a.basket(415, 640, 46, 48, (MANGO, GUAVA, PLUM, MANGO))
    a.basket(515, 675, 52, 54, (GUAVA, MANGO, GUAVA, MANGO, PLUM))
    a.basket(620, 640, 44, 46, (PLUM, MANGO, GUAVA))
    # Séchoir à fruits.
    for x in (690, 800):
        a.log(x, 690, x, 610, 11)
    a.cel('M668 604L822 604L806 632L684 632Z', STRAW, STRAW_D, STRAW_L, (6, 6), 5)
    for i, t in enumerate((MANGO, GUAVA, MANGO, PLUM, GUAVA)):
        a.ball(696 + i * 25, 606, 11, *t)
    for x, y, t in ((300, 660, MANGO), (330, 676, GUAVA), (720, 540, GUAVA)):
        a.ball(x, y, 10, *t)
    a.bush(235, 700, 46)
    return a


def fishers():
    a = Art(31)
    a.water(500, 560, 465, 255)
    a.ground(560, 330, 330, 115, '#efd79a', '#c9a263', '#fff0c4')
    a.palm(300, 330, 200, -34, .95)
    a.palm(845, 345, 225, 30, 1.0)
    for cx, base, w, band, door in ((400, 455, 84, JADE, .1), (690, 470, 92, CORAL, -.1)):
        for dx in (-.95, -.35, .35, .95):
            a.log(cx + dx * w, base + 8, cx + dx * w * 1.05, base + 92, 15)
            a.foam(cx + dx * w * 1.05, base + 96, 17)
        a.cel(f'M{cx - w * 1.35} {base - 4}L{cx + w * 1.35} {base - 4}L{cx + w * 1.45} {base + 30}Q{cx} {base + 44} {cx - w * 1.45} {base + 30}Z', WOOD, WOOD_D, WOOD_L, (6, 10), 6)
        a.hut(cx, base - 4, w, 68, 1.25, band, door, 4, (SUN, SUN_D, SUN_L))
    for i in range(5):
        x = 494 + i * 22
        a.limb(f'M{x} {466 + (i % 2) * 3}L{x + 2} {498}', '#b5764a', '#6f4128', '#e2ab72', 15, 4)
    # Séchoir à poissons.
    a.log(160, 660, 168, 500, 13)
    a.log(330, 672, 322, 508, 13)
    a.log(145, 512, 345, 520, 11)
    a.foam(160, 664, 18)
    a.foam(330, 676, 18)
    for i, t in enumerate(((SEA, SEA_D, SEA_L), (CORAL, CORAL_D, CORAL_L), (SEA, SEA_D, SEA_L), (SUN, SUN_D, SUN_L), (CORAL, CORAL_D, CORAL_L))):
        a.line(f'M{186 + i * 30} 516L{186 + i * 30} 540', INK, 4)
        a.fish(186 + i * 30, 566, .92, 90, t)
    # Filet qui sèche.
    a.log(800, 690, 806, 540, 12)
    a.log(935, 660, 925, 520, 12)
    a.foam(800, 694, 18)
    a.foam(935, 664, 18)
    for i in range(8):
        t = i / 7
        a.line(f'M{806 + 119 * t} {546 - 22 * t + math.sin(t * math.pi) * 34}L{803 + 128 * t} {640 - 24 * t + math.sin(t * math.pi) * 30}', CREAM, 4)
    for i in range(6):
        y = 546 + i * 19
        a.line(f'M805 {y}Q865 {y + 52} 927 {y - 24}', CREAM, 4)
    for i in range(5):
        t = i / 4
        a.ball(805 + 122 * t, 644 - 24 * t + math.sin(t * math.pi) * 30, 7, CORAL, CORAL_D, CORAL_L)
    a.group(540, 712, .62)
    hull(a, 230, 44, SUN_D)
    a.end()
    a.basket(505, 694, 26, 28, ())
    a.fish(505, 662, .75, -14)
    a.foam(540, 748, 110)
    return a
