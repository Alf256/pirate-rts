"""Troisième style : formes trapues, trois tons nets, gros contour, sans grain."""
import math
import random

rnd = random.Random(4)
DARK = '#1d120c'


def mix(a, b, t):
    a, b = (tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (a, b))
    return '#' + ''.join(f'{round(x + (y - x) * t):02x}' for x, y in zip(a, b))


def soft(points, closed=True):
    """Courbe par ces points ; un troisième élément marque un angle vif."""
    n, d = len(points), f'M{points[0][0]:.1f} {points[0][1]:.1f}'
    for i in range(n if closed else n - 1):
        at = lambda k: points[k % n] if closed else points[min(max(k, 0), n - 1)]
        p0, p1, p2, p3 = at(i - 1), at(i), at(i + 1), at(i + 2)
        t = .17
        c1 = (p1[0], p1[1]) if len(p1) > 2 else (p1[0] + (p2[0] - p0[0]) * t, p1[1] + (p2[1] - p0[1]) * t)
        c2 = (p2[0], p2[1]) if len(p2) > 2 else (p2[0] - (p3[0] - p1[0]) * t, p2[1] - (p3[1] - p1[1]) * t)
        d += f'C{c1[0]:.1f} {c1[1]:.1f} {c2[0]:.1f} {c2[1]:.1f} {p2[0]:.1f} {p2[1]:.1f}'
    return d + ('Z' if closed else '')


def jag(cx, cy, rx, ry, n, deep=.16, seed=0):
    """Tache au bord en dents d'herbe."""
    r = random.Random(seed)
    pts = []
    for i in range(n * 2):
        a = math.tau * i / (n * 2) + r.uniform(-.04, .04)
        k = 1 + (r.uniform(.3, 1) * deep if i % 2 else -r.uniform(.3, 1) * deep)
        pts.append((cx + math.cos(a) * rx * k, cy + math.sin(a) * ry * k, 1))
    return pts


class Toon:
    def __init__(self, w, h, seed=4):
        self.w, self.h, self.out, self.defs, self.n = w, h, [], [], 0
        rnd.seed(seed)

    def raw(self, t):
        self.out.append(t)

    def push(self, x=0, y=0, angle=0, sx=1, sy=1):
        self.raw(f'<g transform="translate({x} {y}) rotate({angle}) scale({sx} {sy})">')

    def pop(self):
        self.raw('</g>')

    def flat(self, pts, color, opacity=1):
        self.raw(f'<path d="{soft(pts)}" fill="{color}" opacity="{opacity}"/>')

    def line(self, pts, width=7, color=DARK, opacity=1):
        self.raw(f'<path d="{soft(pts, False)}" fill="none" stroke="{color}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" opacity="{opacity}"/>')

    def form(self, pts, color, dark=(), light=(), ink=None, w=9, cast=(12, 12), rim=7, inner=None, spots=0, d=None):
        """Aplat, ombre portée en bas à droite, reflet en haut à gauche, puis formes d'ombre et de lumière."""
        d = d or soft(pts)
        ink = ink or mix(color, '#120a06', .8)
        lo, hi = mix(color, '#2a1030', .36), mix(color, '#fff3c0', .5)
        self.n += 1
        self.defs.append(f'<clipPath id="t{self.n}"><path d="{d}"/></clipPath>')
        self.raw(f'<g clip-path="url(#t{self.n})"><path d="{d}" fill="{lo}"/><path d="{d}" fill="{color}" transform="translate({-cast[0]} {-cast[1]})"/>')
        if rim:
            self.raw(f'<path d="{d}" fill="none" stroke="{hi}" stroke-width="{rim * 2}" transform="translate({w * .5 + rim * .2} {w * .5 + rim * .2})"/>'
                     f'<path d="{d}" fill="none" stroke="{color}" stroke-width="{rim * 1.5}" transform="translate({-w * .9} {-w * .9})" opacity="0"/>')
            # Le reflet ne reste qu'en haut à gauche.
            self.raw(f'<path d="{d}" fill="{lo}" fill-rule="evenodd" opacity="0"/>')
        if spots:
            xs, ys = [p[0] for p in pts], [p[1] for p in pts]
            for _ in range(spots):
                x, y, r = rnd.uniform(min(xs), max(xs)), rnd.uniform(min(ys), max(ys)), rnd.uniform(5, 13)
                self.raw(f'<ellipse cx="{x:.0f}" cy="{y:.0f}" rx="{r:.0f}" ry="{r * .7:.0f}" fill="{mix(color, "#2a1030", .2)}"/>')
        for shape in dark:
            self.flat(shape, lo)
        for shape in light:
            self.flat(shape, hi)
        if inner:
            inner()
        self.raw('</g>')
        self.raw(f'<path d="{d}" fill="none" stroke="{ink}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="round"/>')

    def feather(self, x, y, angle, long, wide, color, tip=None, w=7, ink=DARK):
        self.push(x, y, angle)
        a, b = wide / 2, long
        pts = [(0, 6, 1), (-a * .7, -b * .2), (-a, -b * .5), (-a * .86, -b * .62), (-a * .5, -b * .6, 1), (-a * .8, -b * .8), (0, -b, 1), (a * .78, -b * .8), (a, -b * .46), (a * .58, -b * .5, 1), (a * .8, -b * .26)]

        def detail():
            if tip:
                self.flat([(-a * 2, -b * .7, 1), (0, -b * .58, 1), (a * 2, -b * .72, 1), (a * 2, -b * 1.2, 1), (-a * 2, -b * 1.2, 1)], tip)
                self.flat([(0, -b * .58, 1), (a * 2, -b * .72, 1), (a * 2, -b * 1.2, 1), (0, -b * 1.2, 1)], mix(tip, '#2a1030', .36))
            self.line([(0, 0), (0, -b * .8)], w * .55, mix(color, '#120a06', .6))
        self.form(pts, color, [[(0, 10, 1), (a * 2, 0, 1), (a * 2, -b * 1.2, 1), (0, -b * 1.1, 1)]], ink=ink, w=w, cast=(0, 0), rim=4, inner=detail)
        self.pop()

    def log(self, x1, y1, x2, y2, r, color='#8a5a33', w=8):
        """Rondin."""
        a = math.atan2(y2 - y1, x2 - x1)
        self.push(x1, y1, math.degrees(a))
        long = math.hypot(x2 - x1, y2 - y1)
        flip = 1 if math.cos(a) >= -.01 else -1
        self.form([(0, -r, 1), (long * .5, -r * .92), (long, -r, 1), (long + r * .35, 0), (long, r, 1), (long * .5, r * .94), (0, r, 1), (-r * .3, 0)], color,
                  [[(-r, r * .25 * flip, 1), (long + r, r * .25 * flip, 1), (long + r, r * 2 * flip, 1), (-r, r * 2 * flip, 1)]], w=w, cast=(0, 0), rim=0,
                  inner=lambda: [self.line([(long * .1, -r * .45 * flip), (long * .55, -r * .5 * flip)], r * .28, mix(color, '#fff3c0', .4)), self.line([(long * .4, 0), (long * .75, r * .06)], w * .5, mix(color, '#120a06', .6))])
        self.pop()

    def rope(self, x, y, w, h, angle=0, turns=3, color='#e3c98d'):
        self.push(x, y, angle)
        for i in range(turns):
            yy = (i - (turns - 1) / 2) * h
            self.form([(-w, yy - h * .5 + 2), (w, yy - h * .5 - 2), (w + 3, yy + h * .4 - 2), (-w - 3, yy + h * .5)], color, w=5, cast=(5, 3), rim=0)
        self.pop()

    def rock(self, x, y, r, color='#a9a590'):
        self.form([(x - r, y + r * .3, 1), (x - r * .85, y - r * .35, 1), (x - r * .2, y - r * .75, 1), (x + r * .55, y - r * .6, 1), (x + r, y, 1), (x + r * .8, y + r * .42, 1), (x - r * .5, y + r * .48, 1)], color,
                  [[(x + r * .1, y + r, 1), (x + r * .25, y - r * .2, 1), (x + r * .6, y - r, 1), (x + r * 2, y - r, 1), (x + r * 2, y + r, 1)]],
                  [[(x - r * .7, y - r * .3, 1), (x - r * .2, y - r * .62, 1), (x + r * .2, y - r * .5, 1), (x - r * .3, y - r * .16, 1)]], w=7, cast=(0, 0), rim=0)

    def tuft(self, x, y, s, color='#5f9a12'):
        self.flat([(x - s, y, 1), (x - s * 1.1, y - s * .7, 1), (x - s * .5, y - s * .35, 1), (x - s * .2, y - s * 1.15, 1), (x + s * .2, y - s * .4, 1), (x + s * .85, y - s * .8, 1), (x + s * .8, y, 1), (x, y + s * .15)], color)

    def bush(self, x, y, s, color='#3f9142'):
        balls = [(-.75, 0, .5), (.75, .02, .48), (-.3, -.35, .58), (.35, -.32, .55), (0, .05, .6)]
        for g, c in ((7, mix(color, '#0b2412', .72)), (0, mix(color, '#0b2a20', .38))):
            for a, b, r in balls:
                self.raw(f'<circle cx="{x + a * s}" cy="{y + b * s}" r="{r * s + g}" fill="{c}"/>')
        for a, b, r in balls:
            self.raw(f'<circle cx="{x + a * s - s * .07}" cy="{y + b * s - s * .1}" r="{r * s * .82}" fill="{color}"/>')
        for a, b, r in balls[:4]:
            self.raw(f'<ellipse cx="{x + a * s - s * .14}" cy="{y + b * s - s * .22}" rx="{r * s * .42}" ry="{r * s * .28}" fill="{mix(color, "#d8f07a", .45)}"/>')

    def meadow(self):
        """Prairie vive, taches en étoile, arbres coupés par le haut."""
        w, h = self.w, self.h
        self.raw(f'<rect width="{w}" height="{h}" fill="#7eb521"/>')
        for i, (x, y, r, c) in enumerate(((.1, .5, .13, '#66a016'), (.86, .42, .17, '#66a016'), (.9, .8, .1, '#66a016'), (.2, .27, .1, '#9ac93a'), (.7, .2, .12, '#66a016'), (.5, .9, .3, '#93c433'), (.06, .8, .09, '#93c433'))):
            self.flat(jag(x * w, y * h, r * w, r * w * .55, 9, .22, i), c)
        for x, y, s in ((.13, .02, 1), (.92, .0, .85)):
            X, Y = x * w, y * h
            self.flat(jag(X + 20, Y + 230 * s, 190 * s, 46 * s, 11, .14, 3), '#55890f')
            self.form([(X - 52 * s, Y, 1), (X - 46 * s, Y + 150 * s), (X - 84 * s, Y + 226 * s, 1), (X - 20 * s, Y + 208 * s), (X + 16 * s, Y + 236 * s, 1), (X + 44 * s, Y + 206 * s), (X + 86 * s, Y + 216 * s, 1), (X + 50 * s, Y + 140 * s), (X + 56 * s, Y, 1)], '#7a5337',
                      [[(X + 10 * s, Y, 1), (X + 14 * s, Y + 130 * s), (X + 40 * s, Y + 260 * s, 1), (X + 120 * s, Y + 240 * s, 1), (X + 90 * s, Y, 1)]], w=9, rim=6)
            for dx, dy, r in ((-150, 10, 100), (150, 6, 104), (0, 20, 130), (-70, 56, 74), (84, 54, 76)):
                self.raw(f'<circle cx="{X + dx * s}" cy="{Y + dy * s}" r="{r * s + 8}" fill="#1f4012"/>')
            for dx, dy, r in ((-150, 10, 100), (150, 6, 104), (0, 20, 130), (-70, 56, 74), (84, 54, 76)):
                self.raw(f'<circle cx="{X + dx * s}" cy="{Y + dy * s}" r="{r * s}" fill="#3c7216"/><circle cx="{X + dx * s - 10}" cy="{Y + dy * s - 22 * s}" r="{r * s * .86}" fill="#529518"/>')
            for dx, dy in ((-160, 20), (-60, 40), (60, 60), (150, 30), (0, 90)):
                self.raw(f'<ellipse cx="{X + dx * s}" cy="{Y + dy * s}" rx="{22 * s}" ry="{12 * s}" fill="#7cbf26"/>')
        self.bush(.33 * w, .1 * h, 54)
        self.bush(.71 * w, .075 * h, 60, '#4a9a3c')
        for _ in range(26):
            self.tuft(rnd.uniform(0, w), rnd.uniform(.24 * h, h), rnd.uniform(9, 17), rnd.choice(['#5f9a12', '#a9d44a']))

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.w} {self.h}" width="{self.w}" height="{self.h}"><defs>' + ''.join(self.defs) + '</defs>' + '\n'.join(self.out) + '</svg>')
