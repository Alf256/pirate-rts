"""Équipages des navires pris : trois marins, le chef de bord et le grand chef."""
from pathlib import Path

from props import *


def ground(t):
    """Un bout de pont, sur la mer."""
    t.raw(f'<rect width="{t.w}" height="{t.h}" fill="#2bb3bd"/>')
    t.flat([(-20, 700), (260, 670), (560, 712), (820, 670), (1030, 700, 1), (1030, 1030, 1), (-20, 1030, 1)], '#1b8fa6')
    for x, y, s in ((110, 150, 36), (890, 420, 38), (100, 560, 38)):
        wave(t, x, y, s)
    for i in range(5):
        y = 872 + i * 34
        t.form([(70 - i * 8, y, 1), (930 + i * 8, y, 1), (938 + i * 8, y + 34, 1), (62 - i * 8, y + 34, 1)], '#a56d42' if i % 2 else '#94603a', ink=INK, w=7, cast=(0, 0), rim=0)
    t.flat([(300, 922), (500, 954), (720, 922), (500, 896)], '#2a1030', .35)


def kilt(t, color, belt=HIDE, band=BONE):
    t.form([(-114, 262, 1), (124, 262, 1), (150, 356, 1), (96, 340, 1), (60, 378, 1), (10, 346, 1), (-44, 378, 1), (-84, 340, 1), (-138, 354, 1)], color, [[(48, 250, 1), (170, 250, 1), (170, 390, 1), (66, 390, 1)]], ink=DARK, w=11, cast=(0, 0), rim=0)
    t.form([(-122, 246), (0, 260), (130, 246), (134, 288), (0, 302), (-126, 288)], belt, ink=DARK, w=11, cast=(0, 0), rim=6, inner=lambda: t.line([(-120, 270), (0, 283), (130, 270)], 9, band))


def arm(t, pts, cuff=GOLD):
    tube(t, pts, 42, SKIN, 12)
    (x, y) = pts[-1]
    fist(t, x, y, 1.05)


def headband(t, color, zig=BONE):
    t.form([(-130, -176), (20, -204), (170, -170), (172, -130), (20, -162), (-128, -134)], color, ink=DARK, w=11, cast=(4, 8), rim=6, inner=lambda: t.line([(-120 + i * 30, -150 - (18 if i % 2 else 0) - (1 - abs(i - 4.5) / 4.5) * 14, 1) for i in range(10)], 7, zig))


def begin(t, cuff):
    ground(t)
    legs(t, 500, 918, .92, cuff)
    t.push(500, 460, 0, .9, .9)


def cord(t, pts):
    """Cordage torsadé le long de points rapprochés."""
    t.line(pts, 40)
    t.line(pts, 22, '#e3c98d')
    for (ax, ay), (bx, by) in zip(pts, pts[1:]):
        steps = max(1, int(math.hypot(bx - ax, by - ay) / 26))
        for i in range(steps):
            x, y = ax + (bx - ax) * i / steps, ay + (by - ay) * i / steps
            t.line([(x - 9, y - 7), (x + 9, y + 7)], 6, '#8a5a2c')


def hauler():
    """Il hale un cordage."""
    t = Toon(1000, 1000, 71)
    begin(t, JADE)
    torso(t, 0, 0)
    kilt(t, RED)
    head(t, 20, -86, 1.02, .8, 0, JADE)
    headband(t, JADE)
    t.feather(120, -186, 22, 118, 42, RED, w=9)
    # Tendu vers la voile, puis mou et lové à ses pieds.
    cord(t, [(470, -500), (214, 22), (28, 236)])
    cord(t, [(28, 236), (-60, 300), (-150, 330), (-220, 390), (-240, 470)])
    for k in range(3):
        cord(t, [(-240 + math.cos(a * math.tau / 14) * 92, 500 - k * 22 + math.sin(a * math.tau / 14) * 26) for a in range(15)])
    arm(t, [(-146, 74), (-190, 190), (28, 236)])
    arm(t, [(146, 70), (262, 110), (214, 22)])
    t.pop()
    return t


def lookout():
    """La vigie, chapeau de paille et main en visière."""
    t = Toon(1000, 1000, 72)
    begin(t, GOLD)
    arm(t, [(-146, 74), (-232, 170), (-150, 250)])
    torso(t, 0, 0)
    kilt(t, BONE, RED, GOLD)
    head(t, 20, -86, 1.02, .5, -1, RED)
    t.form([(-226, -146), (-120, -196), (30, -208), (190, -196), (284, -146), (180, -128), (30, -116), (-120, -128)], '#dba544', [[(60, -220, 1), (330, -200, 1), (330, -100, 1), (60, -100, 1), (100, -150)]], ink=DARK, w=12, cast=(0, 0), rim=0)
    t.form([(-90, -176), (-56, -262), (30, -306), (118, -262), (152, -176), (30, -156)], '#dba544', ink=DARK, w=12, cast=(14, 8), rim=0, inner=lambda: t.line([(-100, -192), (30, -172), (160, -192)], 26, RED))
    arm(t, [(146, 70), (268, 40), (188, -106)])
    t.pop()
    return t


def porter():
    """Le porteur, un sac de vannerie sur l'épaule."""
    t = Toon(1000, 1000, 73)
    begin(t, RED)
    t.form([(-286, -200), (-210, -262), (-120, -210), (-92, -60), (-126, 44), (-226, 52), (-292, -30)], '#d9a24a', ink=DARK, w=12, cast=(18, 12), rim=8, inner=lambda: [t.line([(-310, y), (-190, y + 26), (-80, y)], 8, mix('#d9a24a', INK, .6)) for y in (-160, -110, -10)] and t.line([(-310, -62), (-190, -36), (-80, -62)], 26, JADE))
    torso(t, 0, 0)
    kilt(t, GOLD, JADE, BONE)
    head(t, 40, -86, 1.02, .9, 1, GOLD)
    # Deux tresses.
    for x in (-86, 150):
        for i in range(3):
            t.form([(x - 24, 10 + i * 38), (x + 22, 10 + i * 38), (x + 16, 48 + i * 38), (x - 18, 48 + i * 38)], HAIR, ink=DARK, w=8, **FLAT)
        t.rope(x, 128, 20, 11, turns=2, color=RED)
    arm(t, [(-146, 74), (-270, 110), (-226, 10)])
    arm(t, [(146, 74), (236, 170), (150, 250)])
    t.pop()
    return t


def tiller(t):
    t.log(900, 850, 640, 656, 20, w=11)
    t.rope(676, 683, 28, 12, -52)
    t.log(900, 930, 900, 790, 34, w=11)


def captain():
    """Le chef de bord, à la barre."""
    t = Toon(1000, 1000, 74)
    ground(t)
    # Pagne long et cape de feuilles.
    t.push(500, 460, 0, .9, .9)
    for i, a in enumerate((-34, -22, -10, 10, 22, 34)):
        t.feather(a * 3.6, 40, 180 - a, 390, 104, (JADE, '#2f8f5a')[i % 2], w=9)
    t.pop()
    legs(t, 500, 918, .92, GOLD)
    t.push(500, 460, 0, .9, .9)
    torso(t, 0, 0)
    kilt(t, JADE, GOLD, RED)
    head(t, 20, -86, 1.02, .9, 0, GOLD)
    for k, c in ((-2, JADE), (2, JADE), (-1, GOLD), (1, GOLD), (0, RED)):
        t.feather(20 + k * 44, -180 + abs(k) * 10, k * 13, 150 - abs(k) * 16, 56, c, w=9)
    headband(t, RED)
    arm(t, [(-146, 74), (-240, 170), (-130, 252)])
    t.pop()
    tiller(t)
    t.push(500, 460, 0, .9, .9)
    arm(t, [(146, 70), (244, 130), (224, 232)])
    t.pop()
    return t


def admiral():
    """Le grand chef : grande coiffe, manteau de plumes et bâton au soleil."""
    t = Toon(1000, 1000, 75)
    ground(t)
    t.push(500, 460, 0, .9, .9)
    # Coiffe en éventail, derrière la tête.
    for k in (-5, 5, -4, 4, -3, 3, -2, 2, -1, 1, 0):
        t.feather(20 + k * 12, -120, k * 17, 300 - abs(k) * 8, 82, (RED, GOLD, BLUE)[abs(k) % 3], w=9)
    for i, a in enumerate((-40, -27, -14, 14, 27, 40)):
        t.feather(a * 3.6, 40, 180 - a, 400, 108, (RED, BLUE)[i % 2], GOLD, w=9)
    t.pop()
    legs(t, 500, 918, .92, GOLD)
    t.push(500, 460, 0, .9, .9)
    torso(t, 0, 0)
    kilt(t, RED, GOLD, JADE)
    for k, c in ((-3, RED), (3, RED), (-2, GOLD), (2, GOLD)):
        t.feather(k * 62, 24 + abs(k) * 8, 180 - k * 16, 124, 58, c, w=9)
    # Pectoral au soleil.
    t.form([(-62, 70), (0, 52), (62, 70), (70, 124), (0, 170), (-70, 124)], GOLD, ink=DARK, w=10, cast=(10, 10), rim=6, inner=lambda: t.raw(f'<circle cx="0" cy="108" r="24" fill="{JADE}" stroke="{DARK}" stroke-width="7"/>'))
    head(t, 20, -86, 1.02, 1, 0, RED)
    headband(t, GOLD, RED)
    arm(t, [(-146, 74), (-240, 170), (-130, 252)])
    # Bâton de commandement.
    t.log(300, 500, 268, -150, 17, w=11)
    t.push(264, -196)
    t.raw(f'<circle r="66" fill="{JADE}" stroke="{DARK}" stroke-width="11"/>')
    sun(t, 0, 0, 26)
    t.pop()
    arm(t, [(146, 70), (250, 160), (284, 80)])
    t.pop()
    return t


CREW = (('Haleur', hauler), ('Vigie', lookout), ('Porteur', porter), ('Chef de bord', captain), ('Grand chef', admiral))


if __name__ == '__main__':
    folder = Path(__file__).parent
    for i, (title, draw) in enumerate(CREW):
        (folder / f'equipage-{i + 1}.svg').write_text(draw().svg())
