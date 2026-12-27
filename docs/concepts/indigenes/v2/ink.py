"""Second style : encre brune irrégulière, facettes d'ombre, couleurs sourdes sur papier ancien."""
import math
import random

INK = '#2a170f'
rnd = random.Random(5)


def mix(a, b, t):
    a, b = (tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) for c in (a, b))
    return '#' + ''.join(f'{round(x + (y - x) * t):02x}' for x, y in zip(a, b))


def cut(points, r=9):
    """Polygone aux angles à peine adoucis, comme taillé."""
    n, d = len(points), ''
    for i, (x, y) in enumerate(points):
        (px, py), (nx, ny) = points[i - 1], points[(i + 1) % n]
        a, b = math.hypot(px - x, py - y) or 1, math.hypot(nx - x, ny - y) or 1
        k, m = min(r, a * .4) / a, min(r, b * .4) / b
        d += f'{"L" if d else "M"}{x + (px - x) * k:.1f} {y + (py - y) * k:.1f}Q{x} {y} {x + (nx - x) * m:.1f} {y + (ny - y) * m:.1f}'
    return d + 'Z'


class Sheet:
    def __init__(self, w, h):
        self.w, self.h, self.out, self.defs, self.n = w, h, [], [], 0
        self.x = 0

    def raw(self, text):
        self.out.append(text)

    def push(self, x=0, y=0, angle=0, sx=1, sy=1):
        self.raw(f'<g transform="translate({x} {y}) rotate({angle}) scale({sx} {sy})">')

    def pop(self):
        self.raw('</g>')

    def stroke(self, points, width=5, color=INK, opacity=1.0):
        """Trait de plume : épais au milieu, fin aux bouts."""
        if len(points) == 2:
            (a, b), (c, e) = points
            points = [points[0], ((a + c) / 2 + rnd.uniform(-2, 2), (b + e) / 2 + rnd.uniform(-2, 2)), points[1]]
        dense = []
        for i in range(len(points) - 1):
            p0, p1, p2, p3 = points[max(i - 1, 0)], points[i], points[i + 1], points[min(i + 2, len(points) - 1)]
            for s in range(6):
                t = s / 6
                dense.append(tuple(.5 * (2 * p1[k] + (p2[k] - p0[k]) * t + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t + (3 * p1[k] - p0[k] - 3 * p2[k] + p3[k]) * t ** 3) for k in (0, 1)))
        dense.append(points[-1])
        left, right, n = [], [], len(dense) - 1
        for i, (x, y) in enumerate(dense):
            (ax, ay), (bx, by) = dense[max(i - 1, 0)], dense[min(i + 1, n)]
            q = math.hypot(bx - ax, by - ay) or 1
            w = width * (.12 + .5 * math.sin(math.pi * (i / n) ** .8) ** .7)
            left.append((x - (by - ay) / q * w, y + (bx - ax) / q * w))
            right.append((x + (by - ay) / q * w, y - (bx - ax) / q * w))
        d = 'M' + 'L'.join(f'{x:.1f} {y:.1f}' for x, y in left + right[::-1]) + 'Z'
        self.raw(f'<path d="{d}" fill="{color}" opacity="{opacity}"/>')

    def form(self, points, color, facets=(), lines=(), ink=7, r=9, inner=None, brush=26, seed=None):
        """Une forme : couleur, coups de pinceau, facettes (points, clair ou sombre de -1 à 1), traits, contour."""
        d = cut(points, r) if not isinstance(points, str) else points
        self.n += 1
        self.defs.append(f'<clipPath id="k{self.n}"><path d="{d}"/></clipPath>')
        self.raw(f'<g clip-path="url(#k{self.n})"><path d="{d}" fill="{color}"/>')
        if not isinstance(points, str) and brush:
            xs, ys = [p[0] for p in points], [p[1] for p in points]
            w, h = max(xs) - min(xs), max(ys) - min(ys)
            for _ in range(brush):
                x, y, s = rnd.uniform(min(xs), max(xs)), rnd.uniform(min(ys), max(ys)), rnd.uniform(.1, .3) * min(max(w, h), 220)
                a = rnd.uniform(.9, 1.5)
                tone = '#160a05' if rnd.random() < .45 + .3 * (x - min(xs)) / (w or 1) else '#ffe7b0'
                q = [(x + math.cos(a + t) * s * k, y + math.sin(a + t) * s * k) for t, k in ((0, 1), (.5, .5), (3.1, .9), (3.6, .45))]
                self.raw(f'<path d="{cut(q, 6)}" fill="{tone}" opacity="{rnd.uniform(.04, .1):.2f}"/>')
        for facet, tone in facets:
            shade = mix(color, '#1d0c0a', -tone) if tone < 0 else mix(color, '#ffe9b8', tone)
            self.raw(f'<path d="{cut(facet, 6)}" fill="{shade}"/>')
        if inner:
            inner()
        self.raw(f'<path d="{d}" fill="none" stroke="#190b06" stroke-width="{ink * 3.2}" opacity=".16" transform="translate({-ink * .6} {-ink * .8})"/>')
        self.raw('</g>')
        self.raw(f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{ink}" stroke-linejoin="round"/>'
                 f'<path d="{d}" fill="none" stroke="{INK}" stroke-width="{ink * .7}" stroke-linejoin="round" transform="translate({ink * .28} {ink * .34})"/>')
        for line in lines:
            self.stroke(line, ink * .95)

    def feather(self, x, y, angle, long, wide, color, tip=None, ink=4.5, bend=.08):
        """Plume aux barbes entaillées."""
        self.push(x, y, angle)
        n, left, right = 7, [], []
        for i in range(n + 1):
            t = i / n
            w = wide * math.sin(math.pi * min(.13 + t * .84, 1)) ** .65 * .5
            c = math.sin(t * math.pi) * long * bend
            notch = rnd.random() < .4 and 0 < i < n
            left.append((c - w, -long * t))
            right.append((c + w, -long * t))
            if notch:
                left += [(c - w * .5, -long * (t + .015)), (c - w * 1.02, -long * (t + .06))]
                right += [(c + w * .62, -long * (t + .01)), (c + w * .98, -long * (t + .05))]
        shape = [(0, 6)] + left + [(long * .01, -long * 1.09)] + right[::-1]
        shaft = [(math.sin(t * math.pi) * long * bend, -long * t) for t in (0, .3, .6, .95)]

        def barbs():
            if tip:
                self.raw(f'<path d="{cut([(-wide, -long * .6), (0, -long * .5), (wide, -long * .64), (wide, -long * 1.2), (-wide, -long * 1.2)])}" fill="{tip}"/>')
            self.raw(f'<path d="{cut([(0, 0)] + shaft[1:] + right[::-1], 4)}" fill="#1d0c0a" opacity=".27"/>')
            for i in range(9):
                t = .1 + i * .095
                c = math.sin(t * math.pi) * long * bend
                for side in (-1, 1):
                    self.stroke([(c, -long * t), (c + side * wide * .46, -long * (t + .13))], 2.6, INK if rnd.random() < .7 else '#ffe3a8', .5)
        self.form(shape, color, ink=ink, r=4, inner=barbs, brush=5)
        self.stroke(shaft, 3.4, mix(color, '#ffe9b8', .5))
        self.pop()

    def lash(self, x, y, w, h, angle=0, color='#c9a468', turns=5):
        self.push(x, y, angle)
        self.form([(-w, -h), (w, -h * 1.05), (w * 1.05, h), (-w * .98, h * 1.04)], color, ink=4.5, r=4, brush=5,
                  facets=[([(w * .25, -h * 1.2), (w * 1.2, -h * 1.2), (w * 1.2, h * 1.2), (w * .4, h * 1.2)], -.35)])
        for i in range(1, turns):
            yy = -h + 2 * h * i / turns
            self.stroke([(-w, yy + 2), (w, yy - 2)], 3.6)
        self.pop()

    def grass(self, x, y, s, color='#8a8a3c'):
        for angle in (-46, -24, 26, 48, -8, 12):
            long = s * rnd.uniform(.7, 1.15)
            self.push(x + angle * s * .008, y, angle)
            self.form([(-s * .07, 2), (-s * .06, -long * .5), (s * .02, -long), (s * .08, -long * .45), (s * .07, 2)], mix(color, '#3d4a1c', rnd.uniform(0, .5)), ink=3, r=4, brush=2)
            self.pop()

    def svg(self):
        return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{self.x} 0 {self.w} {self.h}" width="{self.w}" height="{self.h}"><defs>'
                '<filter id="hand" filterUnits="userSpaceOnUse" x="-200" y="0" width="2200" height="1400"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="3" seed="8" result="w"/>'
                '<feDisplacementMap in="SourceGraphic" in2="w" scale="5" xChannelSelector="R" yChannelSelector="G" result="g"/>'
                '<feTurbulence type="fractalNoise" baseFrequency=".014 .02" numOctaves="5" seed="3" result="b"/>'
                '<feColorMatrix in="b" type="matrix" values="0 0 0 0 .16 0 0 0 0 .08 0 0 0 0 .03 0 1.7 0 0 -.78" result="wash"/><feComposite in="wash" in2="g" operator="in" result="wi"/>'
                '<feBlend in="wi" in2="g" mode="soft-light" result="m"/>'
                '<feTurbulence type="fractalNoise" baseFrequency=".55" numOctaves="2" seed="2" result="f"/>'
                '<feColorMatrix in="f" type="matrix" values="0 0 0 0 .2 0 0 0 0 .1 0 0 0 0 .04 0 0 1.5 0 -.62" result="grain"/><feComposite in="grain" in2="g" operator="in" result="gi"/>'
                '<feBlend in="gi" in2="m" mode="multiply"/></filter>'
                '<filter id="paper" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".006 .009" numOctaves="5" seed="12"/>'
                '<feColorMatrix type="matrix" values="0 0 0 0 .72 0 0 0 0 .5 0 0 0 0 .26 0 1.5 0 0 -.62"/></filter>'
                + ''.join(self.defs) + f'</defs><rect x="{self.x}" width="100%" height="100%" fill="#f3e3c3"/><rect x="{self.x}" width="100%" height="100%" filter="url(#paper)" opacity=".55"/>'
                '<g filter="url(#hand)">' + '\n'.join(self.out) + '</g></svg>')
