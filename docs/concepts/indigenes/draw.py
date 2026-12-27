"""Atelier des croquis de la faction indigène : contour épais, aplats ombrés, grain de peinture. Écrit des SVG."""
import math
import random
import sys
from pathlib import Path

INK = '#2b1912'
JADE, JADE_D, JADE_L = '#1fae93', '#0f6f69', '#7fe3c4'
CORAL, CORAL_D, CORAL_L = '#e8553d', '#9c2b2a', '#ff9a76'
SUN, SUN_D, SUN_L = '#f6b92e', '#bf7414', '#ffe48a'
STRAW, STRAW_D, STRAW_L = '#dda64a', '#94602a', '#f8d588'
WOOD, WOOD_D, WOOD_L = '#a2643a', '#5f3522', '#d3965c'
SKIN, SKIN_D, SKIN_L = '#b9703f', '#7c4227', '#e0a06a'
HAIR, HAIR_L = '#2a1c1f', '#5b4350'
LEAF, LEAF_D, LEAF_L = '#5fa83a', '#2c6636', '#a9d95a'
CREAM, CREAM_D, CREAM_L = '#f1dfb6', '#b8925f', '#fff6dc'
SEA, SEA_D, SEA_L = '#35b7c4', '#1b7f9d', '#a5ecE5'

rnd = random.Random(7)


class Art:
    def __init__(self, seed=7):
        self.out, self.defs, self.count = [], [], 0
        rnd.seed(seed)

    def raw(self, text):
        self.out.append(text)

    def line(self, d, color=INK, width=5, opacity=1.0, dash=''):
        dash = f' stroke-dasharray="{dash}"' if dash else ''
        self.raw(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{width}" opacity="{opacity}" stroke-linecap="round" stroke-linejoin="round"{dash}/>')

    def flat(self, d, color, opacity=1.0):
        self.raw(f'<path d="{d}" fill="{color}" opacity="{opacity}"/>')

    def cel(self, d, main, dark, light, shift=(12, 12), ink=7, inner=None):
        """Une forme peinte : ombre en bas à droite, liseré clair en haut à gauche, contour à l'encre."""
        self.count += 1
        name = f'c{self.count}'
        self.defs.append(f'<clipPath id="{name}"><path d="{d}"/></clipPath>')
        self.raw(f'<g clip-path="url(#{name})"><path d="{d}" fill="{dark}"/>'
                 f'<path d="{d}" fill="{main}" transform="translate({-shift[0]} {-shift[1]})"/>'
                 f'<path d="{d}" fill="none" stroke="{light}" stroke-width="{ink * 1.5}" opacity=".75" transform="translate({ink * .75} {ink * .75})"/>')
        if inner:
            inner()
        self.raw('</g>')
        self.line(d, INK, ink)

    def limb(self, d, color, dark, light, width, ink=6):
        """Un rondin, un bras ou une jambe : un trait épais ombré."""
        self.line(d, INK, width + 2 * ink)
        self.line(d, dark, width)
        self.raw(f'<g transform="translate({-width * .13} {-width * .13})">')
        self.line(d, color, width * .72)
        self.raw('</g>')
        self.raw(f'<g transform="translate({-width * .22} {-width * .22})">')
        self.line(d, light, width * .16, .8)
        self.raw('</g>')

    def log(self, x1, y1, x2, y2, width=16):
        self.limb(f'M{x1} {y1}L{x2} {y2}', WOOD, WOOD_D, WOOD_L, width, 5)

    def lash(self, x, y, size=13):
        for k in (-1, 0, 1):
            self.line(f'M{x - size} {y + k * 6 + 3}L{x + size} {y + k * 6 - 3}', INK, 7)
            self.line(f'M{x - size} {y + k * 6 + 3}L{x + size} {y + k * 6 - 3}', CREAM, 3)

    # Sol et eau -----------------------------------------------------------

    def ground(self, cx, cy, w, h, main='#8fbf4d', dark='#4f8a3c', light='#c8e070'):
        self.raw(f'<ellipse cx="{cx + 10}" cy="{cy + 26}" rx="{w * 1.03}" ry="{h * 1.05}" fill="#1c2b2b" opacity=".22"/>')
        self.cel(blob(cx, cy + 14, w, h, 16, .05), '#c98f4e', '#8a5630', '#e9bd77', (0, 8), 6)
        self.cel(blob(cx, cy, w * .97, h * .92, 16, .05), main, dark, light, (10, 12), 5)
        for _ in range(int(w / 16)):
            a, r = rnd.uniform(0, math.tau), rnd.uniform(.2, .85)
            self.tuft(cx + math.cos(a) * w * r, cy + math.sin(a) * h * r, dark, rnd.uniform(5, 9))

    def tuft(self, x, y, color, s):
        self.line(f'M{x - s} {y - s}L{x - s * .3} {y}M{x} {y - s * 1.5}L{x} {y}M{x + s} {y - s}L{x + s * .3} {y}', color, 3, .8)

    def water(self, cx, cy, w, h):
        self.cel(blob(cx, cy, w, h, 16, .05), SEA, SEA_D, SEA_L, (8, 14), 5)
        for _ in range(int(w / 14)):
            a, r = rnd.uniform(0, math.tau), rnd.uniform(.1, .82)
            x, y, s = cx + math.cos(a) * w * r, cy + math.sin(a) * h * r, rnd.uniform(12, 26)
            self.line(f'M{x - s} {y}q{s / 2} {-s * .35} {s} 0q{s / 2} {-s * .35} {s} 0', '#e4fff7', 4, .75)

    def foam(self, x, y, w):
        self.line(f'M{x - w} {y}q{w / 3} 10 {w * .66} 0t{w * .66} 0t{w * .66} 0', '#f0fffb', 8, .95)

    # Toits et huttes ------------------------------------------------------

    def thatch(self, cx, top, base, w, rows=4, sag=.2, lean=0):
        """Toit conique en paille, par rangs qui se recouvrent."""
        span = base - top
        for row in range(rows):
            t1 = 1 - row / rows
            t0 = max(t1 - 1 / rows - .12, 0)
            low, high = w * t1 ** .82, w * t0 ** .82
            y1, y0 = top + span * t1, top + span * t0
            x1, x0 = cx + lean * (1 - t1), cx + lean * (1 - t0)
            bow = low * sag
            steps = max(int(low / 9), 5)
            fringe = []
            for i in range(steps * 2 + 1):
                u = 1 - i / steps
                drop = (0 if i % 2 else 13) + rnd.uniform(-3, 5)
                fringe.append((x1 + u * low, y1 + bow * (1 - u * u) + drop - 6))
            d = f'M{x0 - high} {y0}Q{x0} {y0 + high * sag * 1.2} {x0 + high} {y0}L' + 'L'.join(f'{x:.1f} {y:.1f}' for x, y in fringe) + 'Z'

            def strands():
                for i in range(int(steps * 1.6)):
                    u = -1 + 2 * (i + rnd.random()) / (steps * 1.6)
                    ya, yb = y0 + high * sag * (1 - u * u), y1 + bow * (1 - u * u)
                    k0, k1 = rnd.uniform(0, .45), rnd.uniform(.6, 1.05)
                    xa, xb = x0 + u * high, x1 + u * low
                    self.line(f'M{xa + (xb - xa) * k0} {ya + (yb - ya) * k0}L{xa + (xb - xa) * k1} {ya + (yb - ya) * k1}',
                              rnd.choice([STRAW_D, STRAW_D, STRAW_L]), rnd.uniform(2.5, 4.5), .65)
                # L'ombre du rang du dessus.
                self.line(f'M{x0 - high} {y0 + 16}Q{x0} {y0 + 16 + high * sag * 2.2} {x0 + high} {y0 + 16}', '#6d3f1c', 20, .32)
            self.cel(d, STRAW, STRAW_D, STRAW_L, (w * .12, 7), 5.5, strands)

    def wall(self, cx, y0, y1, w, color=CREAM, dark=CREAM_D, light=CREAM_L, band=None, open_side=False):
        bow = w * .2
        d = f'M{cx - w} {y0}L{cx - w} {y1}Q{cx} {y1 + bow * 2} {cx + w} {y1}L{cx + w} {y0}Z'

        def canes():
            for i in range(1, int(w / 9)):
                u = -1 + 2 * i / int(w / 9)
                self.line(f'M{cx + u * w} {y0}L{cx + u * w} {y1 + bow * (1 - u * u)}', dark, 3.5, .6)
            self.flat(f'M{cx - w} {y0}L{cx + w} {y0}L{cx + w} {y0 + 14}Q{cx} {y0 + 30 + bow} {cx - w} {y0 + 14}Z', '#5a2f1c', .45)
            if band:
                yb = y0 + (y1 - y0) * .62
                self.line(f'M{cx - w} {yb}Q{cx} {yb + bow * 2} {cx + w} {yb}', band, 24)
                n = max(int(w / 13), 3)
                pts = []
                for i in range(n * 2 + 1):
                    u = -1 + i / n
                    pts.append(f'{cx + u * w:.1f} {yb + bow * (1 - u * u) + (7 if i % 2 else -7):.1f}')
                self.line('M' + 'L'.join(pts), CREAM_L, 4)
        self.cel(d, color, dark, light, (w * .22, 0), 6, canes)

    def door(self, cx, y, w, h, cloth=None):
        d = f'M{cx - w} {y}L{cx - w * .85} {y - h * .75}Q{cx} {y - h * 1.2} {cx + w * .85} {y - h * .75}L{cx + w} {y}Q{cx} {y + w * .25} {cx - w} {y}Z'
        self.cel(d, '#4a2a22', '#2c1613', '#7a4630', (-8, -4), 6)
        if cloth:
            c = f'M{cx - w * .85} {y - h * .78}Q{cx} {y - h * 1.18} {cx + w * .85} {y - h * .78}Q{cx + w * .2} {y - h * .5} {cx + w * .55} {y - h * .1}Q{cx + w * .1} {y - h * .45} {cx - w * .85} {y - h * .78}Z'
            self.cel(c, cloth[0], cloth[1], cloth[2], (6, 4), 4)

    def hut(self, cx, base, w, h, roof=1.35, band=JADE, door=0, rows=4, cloth=(CORAL, CORAL_D, CORAL_L)):
        """Hutte ronde. `base` : le sol, `h` : hauteur du mur."""
        self.raw(f'<ellipse cx="{cx + w * .25}" cy="{base + w * .22}" rx="{w * 1.35}" ry="{w * .32}" fill="#1d3a22" opacity=".35"/>')
        self.wall(cx, base - h, base, w, band=band)
        self.door(cx + door * w, base + w * .19 * (1 - door * door) - 1, w * .27, h * .82, cloth)
        top = base - h - w * roof
        self.thatch(cx, top, base - h + 8, w * 1.36, rows)
        self.cel(f'M{cx - 15} {top + 20}Q{cx - 18} {top - 6} {cx} {top - 16}Q{cx + 18} {top - 6} {cx + 15} {top + 20}Q{cx} {top + 28} {cx - 15} {top + 20}Z', WOOD, WOOD_D, WOOD_L, (5, 3), 5)

    # Plantes --------------------------------------------------------------

    def palm(self, x, y, h, bend=30, s=1.0, nuts=True):
        tx, ty = x + bend, y - h
        path = f'M{x} {y}Q{x - bend * .3} {y - h * .55} {tx} {ty}'
        self.limb(path, WOOD, WOOD_D, WOOD_L, 20 * s, 6)
        for i in range(1, 9):
            t = i / 9
            px = (1 - t) ** 2 * x + 2 * t * (1 - t) * (x - bend * .3) + t * t * tx
            py = (1 - t) ** 2 * y + 2 * t * (1 - t) * (y - h * .55) + t * t * ty
            self.line(f'M{px - 8 * s} {py - 2}q{8 * s} 6 {16 * s} 0', INK, 3, .6)
        for angle, long in ((-165, 1), (-15, 1), (-140, .9), (-40, .95), (170, .85), (12, .85), (-112, .72), (-70, .75)):
            self.frond(tx, ty, angle, 105 * s * long, s)
        if nuts:
            for dx, dy in ((-12, 10), (9, 13)):
                self.ball(tx + dx * s, ty + dy * s, 11 * s, '#a8703a', '#5f3522', '#dca566')

    def frond(self, x, y, angle, long, s=1.0, tones=(LEAF, LEAF_D, LEAF_L)):
        a = math.radians(angle)
        ex, ey = x + math.cos(a) * long, y + math.sin(a) * long * .75 + long * .38
        mx, my = x + math.cos(a) * long * .6, y + math.sin(a) * long * .95 - long * .12
        n = 7
        up, down = [], []
        for i in range(n + 1):
            t = i / n
            px = (1 - t) ** 2 * x + 2 * t * (1 - t) * mx + t * t * ex
            py = (1 - t) ** 2 * y + 2 * t * (1 - t) * my + t * t * ey
            wide = math.sin(math.pi * min(t * .92 + .08, 1)) * 21 * s
            side = 1 if math.cos(a) >= 0 else -1
            up.append((px, py - wide * .62))
            down.append((px + side * 7 * s, py + wide * 1.1))
            down.append((px + side * 2, py + wide * .45))
        d = f'M{x} {y}L' + 'L'.join(f'{px:.1f} {py:.1f}' for px, py in up) + f'L{ex:.1f} {ey:.1f}L' + 'L'.join(f'{px:.1f} {py:.1f}' for px, py in reversed(down)) + 'Z'
        self.cel(d, *tones, (3, 7), 5, lambda: self.line(f'M{x} {y}Q{mx} {my} {ex} {ey}', tones[2], 3.5, .9))

    def tree(self, x, y, r, trunk=80, fruit=None, tones=(LEAF, LEAF_D, LEAF_L), count=9):
        self.raw(f'<ellipse cx="{x + 14}" cy="{y + 4}" rx="{r * .95}" ry="{r * .26}" fill="#1d3a22" opacity=".35"/>')
        self.limb(f'M{x} {y}Q{x - 8} {y - trunk * .5} {x + 2} {y - trunk}', WOOD, WOOD_D, WOOD_L, r * .24, 6)
        self.limb(f'M{x} {y - trunk * .55}Q{x + r * .3} {y - trunk * .8} {x + r * .45} {y - trunk * 1.1}', WOOD, WOOD_D, WOOD_L, r * .13, 5)
        cy = y - trunk - r * .55
        balls = [(0, -.42, .62), (-.55, -.08, .52), (.56, -.1, .52), (-.25, .24, .5), (.3, .26, .48), (0, 0, .7)]
        for bx, by, br in balls:
            self.raw(f'<circle cx="{x + bx * r}" cy="{cy + by * r}" r="{br * r + 6}" fill="{INK}"/>')
        for bx, by, br in balls:
            self.raw(f'<circle cx="{x + bx * r}" cy="{cy + by * r}" r="{br * r}" fill="{tones[1]}"/>')
        for bx, by, br in balls:
            self.raw(f'<circle cx="{x + bx * r - r * .07}" cy="{cy + by * r - r * .1}" r="{br * r * .86}" fill="{tones[0]}"/>')
        for bx, by, br in balls[:3]:
            self.raw(f'<ellipse cx="{x + bx * r - r * .16}" cy="{cy + by * r - r * .2}" rx="{br * r * .5}" ry="{br * r * .38}" fill="{tones[2]}" opacity=".85"/>')
        for _ in range(16):
            a, q = rnd.uniform(0, math.tau), rnd.uniform(.1, .85)
            px, py, s = x + math.cos(a) * r * q, cy + math.sin(a) * r * q * .8, r * .07
            self.line(f'M{px - s} {py}q{s} {s * 1.2} {s * 2} 0', tones[1], 4, .8)
        if fruit:
            for i in range(count):
                a = i * 2.4
                q = .92 * math.sqrt((i + .4) / count)
                self.ball(x + math.cos(a) * r * q * .95, cy + r * .12 + math.sin(a) * r * q * .65, r * .115, *fruit)

    def bush(self, x, y, s, tones=(LEAF, LEAF_D, LEAF_L)):
        for angle in (-160, -20, -130, -50, -90):
            a = math.radians(angle)
            ex, ey = x + math.cos(a) * s, y + math.sin(a) * s
            nx, ny = -math.sin(a) * s * .22, math.cos(a) * s * .22
            mx, my = (x + ex) / 2, (y + ey) / 2
            self.cel(f'M{x} {y}Q{mx + nx} {my + ny} {ex} {ey}Q{mx - nx} {my - ny} {x} {y}Z', *tones, (4, 4), 4.5)

    def ball(self, x, y, r, main, dark, light):
        self.raw(f'<circle cx="{x}" cy="{y}" r="{r + 2}" fill="{dark}" stroke="{INK}" stroke-width="{max(3.5, r * .3)}"/>'
                 f'<circle cx="{x - r * .15}" cy="{y - r * .18}" r="{r * .82}" fill="{main}"/>'
                 f'<ellipse cx="{x - r * .35}" cy="{y - r * .4}" rx="{r * .3}" ry="{r * .22}" fill="{light}"/>')

    # Objets ---------------------------------------------------------------

    def basket(self, x, y, w, h, fruits=()):
        for i, tones in enumerate(fruits):
            k = i - (len(fruits) - 1) / 2
            self.ball(x + k * w * 1.5 / len(fruits), y - h - w * .12 + abs(k) * 3, w * .36, *tones)
        d = f'M{x - w} {y - h}Q{x} {y - h + w * .42} {x + w} {y - h}L{x + w * .74} {y}Q{x} {y + w * .3} {x - w * .74} {y}Z'

        def weave():
            for i in range(1, 4):
                yy = y - h + h * i / 4
                self.line(f'M{x - w} {yy}Q{x} {yy + w * .4} {x + w} {yy}', STRAW_D, 4, .8, '9 6')
            self.line(f'M{x - w} {y - h * .52}Q{x} {y - h * .52 + w * .4} {x + w} {y - h * .52}', JADE, 7)
        self.cel(d, STRAW, STRAW_D, STRAW_L, (w * .25, 4), 5.5, weave)

    def pot(self, x, y, s, color=(CORAL, CORAL_D, CORAL_L)):
        d = f'M{x - s * .45} {y - s * 1.5}Q{x} {y - s * 1.35} {x + s * .45} {y - s * 1.5}L{x + s * .38} {y - s * 1.2}Q{x + s * 1.15} {y - s * .75} {x + s * .5} {y}Q{x} {y + s * .16} {x - s * .5} {y}Q{x - s * 1.15} {y - s * .75} {x - s * .38} {y - s * 1.2}Z'
        self.cel(d, *color, (s * .28, 4), 5, lambda: self.line(f'M{x - s} {y - s * .66}l{s * .25} {-s * .2}l{s * .25} {s * .2}l{s * .25} {-s * .2}l{s * .25} {s * .2}l{s * .25} {-s * .2}l{s * .25} {s * .2}l{s * .25} {-s * .2}l{s * .25} {s * .2}', CREAM_L, 4))

    def fire(self, x, y, s):
        self.raw(f'<ellipse cx="{x}" cy="{y}" rx="{s * 2.6}" ry="{s * 1.1}" fill="#ffcf5a" opacity=".32"/>')
        for a in (-1, 1):
            self.log(x - a * s * .9, y + s * .18, x + a * s * .6, y - s * .12, s * .3)
        for k, color in ((1, CORAL), (.72, SUN), (.42, SUN_L)):
            h, w = s * 2.3 * k, s * .85 * k
            d = f'M{x - w} {y}Q{x - w * 1.3} {y - h * .45} {x - w * .3} {y - h * .62}Q{x - w * .2} {y - h * .85} {x + w * .15} {y - h}Q{x + w * .3} {y - h * .7} {x + w * .75} {y - h * .55}Q{x + w * 1.35} {y - h * .3} {x + w} {y}Q{x} {y + w * .5} {x - w} {y}Z'
            self.flat(d, color)
            if k == 1:
                self.line(d, INK, 5)
        for i in range(7):
            a = math.pi * i / 6
            self.ball(x - math.cos(a) * s * 1.35, y + math.sin(a) * s * .42 + 3, s * .2, '#a7a39a', '#66625f', '#d9d5c7')

    def fish(self, x, y, s, angle=0, tones=(SEA, SEA_D, SEA_L)):
        self.raw(f'<g transform="translate({x} {y}) rotate({angle}) scale({s})">')
        self.cel('M-26 0Q-6 -20 18 -6L36 -17Q31 0 36 17L18 6Q-6 20 -26 0Z', *tones, (3, 7), 4.5, lambda: self.flat('M-26 0Q-6 26 18 6L18 0Q-6 10 -26 0Z', '#fff4d6', .7))
        self.raw(f'<circle cx="-13" cy="-3" r="3.6" fill="{INK}"/></g>')

    def feather(self, x, y, angle, long, tones, wide=.2, ink=4.5):
        self.raw(f'<g transform="translate({x} {y}) rotate({angle})">')
        w = long * wide
        self.cel(f'M0 0Q{-w * 1.15} {-long * .45} {-w * .35} {-long * .88}Q0 {-long * 1.06} {w * .35} {-long * .88}Q{w * 1.15} {-long * .45} 0 0Z', *tones, (w * .35, 0), ink,
                 lambda: self.line(f'M0 0L0 {-long * .88}', tones[2], 3, .9))
        self.raw('</g>')

    def spear(self, x1, y1, x2, y2, width=9):
        self.limb(f'M{x1} {y1}L{x2} {y2}', WOOD, WOOD_D, WOOD_L, width, 4.5)
        a = math.degrees(math.atan2(y2 - y1, x2 - x1)) + 90
        self.raw(f'<g transform="translate({x2} {y2}) rotate({a})">')
        self.cel('M-11 6Q-13 -14 0 -40Q13 -14 11 6Q0 12 -11 6Z', '#b9c0bd', '#6f7a80', '#f3f7ee', (6, 0), 4.5)
        self.raw('</g>')
        self.lash(x2, y2 + 8 if abs(x2 - x1) < 30 else y2, 8)

    def group(self, x, y, scale=1.0, flip=False):
        self.raw(f'<g transform="translate({x} {y}) scale({-scale if flip else scale} {scale})">')

    def end(self):
        self.raw('</g>')

    def svg(self, w=1000, h=860):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" width="{w}" height="{h}"><defs>'
                '<filter id="paint" x="-2%" y="-2%" width="104%" height="104%">'
                '<feTurbulence type="fractalNoise" baseFrequency=".016" numOctaves="2" seed="4" result="wave"/>'
                '<feDisplacementMap in="SourceGraphic" in2="wave" scale="5" xChannelSelector="R" yChannelSelector="G" result="hand"/>'
                '<feTurbulence type="fractalNoise" baseFrequency=".035 .09" numOctaves="4" seed="9" result="noise"/>'
                '<feColorMatrix in="noise" type="matrix" values="0 0 0 0 .5  0 0 0 0 .42  0 0 0 0 .3  1.5 0 0 0 -.52" result="stain"/>'
                '<feComposite in="stain" in2="hand" operator="in" result="grain"/>'
                '<feBlend in="grain" in2="hand" mode="soft-light" result="painted"/>'
                '<feComposite in="painted" in2="hand" operator="in"/></filter>'
                + ''.join(self.defs) + '</defs><g filter="url(#paint)">' + '\n'.join(self.out) + '</g></svg>')


def blob(cx, cy, w, h, n=14, wobble=.06):
    pts = []
    for i in range(n):
        a, r = math.tau * i / n, 1 + rnd.uniform(-wobble, wobble)
        pts.append((cx + math.cos(a) * w * r, cy + math.sin(a) * h * r))
    d = ''
    for i in range(n):
        x0, y0 = pts[i]
        x1, y1 = pts[(i + 1) % n]
        mx, my = (x0 + x1) / 2, (y0 + y1) / 2
        d += f'M{mx:.1f} {my:.1f}' if not i else ''
        x2, y2 = pts[(i + 2) % n]
        d += f'Q{x1:.1f} {y1:.1f} {(x1 + x2) / 2:.1f} {(y1 + y2) / 2:.1f}'
    return d + 'Z'
