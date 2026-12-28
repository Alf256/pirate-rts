"""La grande pirogue, navire amiral des Indigènes, troisième style."""
from units import *


def prow(t, x, y, s, flip=False):
    """Tête de perroquet sculptée au bout de la coque ; (x, y) : le bas du cou."""
    t.push(x, y, 0, -s if flip else s, s)
    for k, c in ((-46, RED), (-24, GOLD), (-68, BLUE)):
        t.feather(-22, -92, k, 92, 36, c, w=9)
    t.form([(-34, 26, 1), (-44, -40), (-34, -104), (12, -130), (54, -104), (58, -60), (40, -26), (44, 26, 1)], RED, [[(20, 40, 1), (26, -40), (40, -120, 1), (90, -120, 1), (90, 40, 1)]], ink=DARK, w=11, cast=(0, 0), rim=7)
    t.form([(44, -106), (86, -100), (108, -62), (98, -22, 1), (78, -48), (48, -56)], GOLD, [[(60, -70, 1), (120, -60, 1), (110, 0, 1), (70, -40, 1)]], ink=DARK, w=10, cast=(0, 0), rim=5)
    t.raw(f'<circle cx="20" cy="-82" r="17" fill="#fff6dc" stroke="{DARK}" stroke-width="8"/><circle cx="25" cy="-80" r="7" fill="{DARK}"/>')
    t.line([(-30, 6), (0, 14), (40, 6)], 9, GOLD)
    t.pop()


def long_hull(t, x, y, s, band, back=False):
    """Longue coque aux bouts dressés."""
    t.push(x, y, 0, s, s)
    pts = [(-500, -112, 1), (-440, -104, 1), (-410, -30), (-330, 2), (0, 12), (330, 2), (410, -30), (440, -104, 1), (500, -112, 1), (490, -20), (430, 66), (330, 112), (0, 122), (-330, 112), (-430, 66), (-490, -20)]

    def paint():
        t.line([(-520, -10), (-400, 32), (0, 46), (400, 32), (520, -10)], 48, band)
        for i in range(17):
            a = -376 + i * 47
            yy = 58 - (a / 400) ** 2 * 12
            t.flat([(a - 19, yy, 1), (a, yy - 32, 1), (a + 19, yy, 1)], BONE)
    t.form(pts, '#7a4a2c' if back else '#a5683a', [[(-520, 78, 1), (0, 92), (520, 78, 1), (520, 200, 1), (-520, 200, 1)]], ink=DARK, w=13, cast=(0, 0), rim=8, inner=paint)
    t.pop()


def claw(t, x, y, s, w=1.0):
    """Voile en pince ; (x, y) : son pied."""
    t.push(x, y, 0, s * w, s)
    sail = [(-6, -10, 1), (-164, -130), (-262, -280), (-308, -478, 1), (-164, -442), (-2, -332, 1), (156, -450), (328, -496, 1), (286, -290), (178, -128), (18, -10, 1)]

    def cloth():
        t.line([(-324, -470), (-164, -424), (-2, -310, 1), (160, -432), (346, -490)], 84, JADE)
        t.line([(-314, -394), (-164, -344), (-2, -234, 1), (168, -354), (336, -410)], 24, RED)
        t.flat([(6, -370, 1), (346, -540, 1), (346, 20, 1), (6, 20, 1), (66, -160)], '#2a1030', .26)
    t.form(sail, '#f3e2b4', ink=DARK, w=13, cast=(0, 0), rim=10, inner=cloth)
    t.log(0, 4, -318, -504, 14, w=10)
    t.log(12, 4, 338, -522, 14, w=10)
    t.pop()


def flagship():
    t = Toon(1200, 1100, 61)
    t.raw('<rect width="1200" height="1100" fill="#2bb3bd"/>')
    t.flat([(-20, 700), (300, 668), (640, 716), (960, 670), (1230, 700, 1), (1230, 1120, 1), (-20, 1120, 1)], '#1b8fa6')
    for x, y, s in ((110, 170, 40), (1080, 220, 42), (130, 500, 38), (1090, 540, 36), (110, 1040, 42), (1080, 1050, 44)):
        wave(t, x, y, s)
    t.push(600, 1010, 0, .86, .86)
    t.push(-600, -980)
    # Mât, grande voile et panache.
    t.log(600, 800, 596, 70, 22, w=12)
    claw(t, 594, 600, 1.06)
    t.push(594, 340)
    sun(t, 0, 0, 52)
    t.pop()
    t.rope(598, 606, 38, 16, turns=4)
    for k, c in ((-1.6, BLUE), (-.8, RED), (.8, GOLD), (1.6, JADE), (0, BLUE)):
        t.feather(596 + k * 9, 82, k * 24, 112, 42, c, w=9)
    # Seconde coque, derrière, et la plateforme.
    long_hull(t, 626, 790, .98, RED, True)
    # Pagayeurs.
    for x, flip in ((244, True), (358, True), (842, False), (956, False)):
        paddler(t, x, 716, .46, flip)
    # Cabine de chaume au pied du mât.
    t.form([(392, 786, 1), (808, 786, 1), (828, 824, 1), (372, 824, 1)], '#a56d42', ink=DARK, w=11, cast=(0, 12), rim=6)
    hut(t, 600, 800, 122, 92, 176, 3, 6, JADE)
    long_hull(t, 600, 862, 1.06, JADE)
    prow(t, 1100, 762, 1.0)
    prow(t, 100, 762, 1.0, True)
    # Écus aux flancs.
    for x in (330, 870):
        emblem(t, x, 890, .56)
    t.line([(80, 1000), (320, 1016), (600, 1020), (880, 1016), (1120, 998)], 13, '#c9f5e6')
    splash(t, 600, 1062, 90)
    t.pop()
    t.pop()
    return t


if __name__ == '__main__':
    (Path(__file__).parent / 'grande-pirogue.svg').write_text(flagship().svg())
