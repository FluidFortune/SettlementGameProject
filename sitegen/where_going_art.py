#!/usr/bin/env python3
"""Concept art for the "Where we're going" page (19 Dec 2026): Hill Valley and Los Angeles as they're heading.

Writes art/hill-valley-ahead.svg and art/los-angeles-ahead.svg into the site, in the flat schematic style of the other
concept art (art/town.svg and the rest). These are illustrations of plans, not screenshots, and each says so on it.
Original designs only (the Hill Valley pack's content guard): no real marques, brands or film designs.
"""
import math
import random
import sys

SITE = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/projectsettlement'


def f(v):
    return ('%.1f' % v).rstrip('0').rstrip('.')


class Svg:
    def __init__(self, w=1000, h=600):
        self.w, self.h = w, h
        self.parts = []
        self.defs = []

    def add(self, s):
        self.parts.append(s)

    def rect(self, x, y, w, h, fill, extra=''):
        self.add(f'<rect x="{f(x)}" y="{f(y)}" width="{f(w)}" height="{f(h)}" fill="{fill}"{extra}/>')

    def poly(self, pts, fill, extra=''):
        self.add('<path d="M' + ' '.join(f'{f(x)} {f(y)}' for x, y in pts) + f'Z" fill="{fill}"{extra}/>')

    def path(self, d, fill='none', extra=''):
        self.add(f'<path d="{d}" fill="{fill}"{extra}/>')

    def circle(self, x, y, r, fill, extra=''):
        self.add(f'<circle cx="{f(x)}" cy="{f(y)}" r="{f(r)}" fill="{fill}"{extra}/>')

    def text(self, x, y, s, size, fill, extra=''):
        self.add(f'<text x="{f(x)}" y="{f(y)}" font-size="{size}" fill="{fill}" font-family="system-ui,-apple-system,Segoe UI,sans-serif"{extra}>{s}</text>')

    def out(self, title, label):
        head = (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {self.w} {self.h}" role="img" aria-label="{label}">'
                f'<title>{title}</title><defs>{"".join(self.defs)}</defs>')
        return head + ''.join(self.parts) + '</svg>\n'


def tree(s, x, y, size, col, trunk='#795840'):
    s.add(f'<ellipse cx="{f(x)}" cy="{f(y)}" rx="{f(size * 0.55)}" ry="{f(size * 0.18)}" fill="#435c40" opacity=".28"/>')
    s.rect(x - size * 0.07, y - size * 0.35, size * 0.14, size * 0.35, trunk)
    s.circle(x, y - size * 0.62, size * 0.42, col)


def palm(s, x, y, h):
    s.path(f'M{f(x)} {f(y)}Q{f(x + h * 0.08)} {f(y - h * 0.5)} {f(x + h * 0.03)} {f(y - h)}', extra=f' stroke="#6d5a46" stroke-width="{f(max(1.6, h * 0.05))}"')
    tx, ty = x + h * 0.03, y - h
    for a in range(0, 360, 45):
        r = math.radians(a)
        ex, ey = tx + math.cos(r) * h * 0.28, ty + math.sin(r) * h * 0.13 + h * 0.06
        s.path(f'M{f(tx)} {f(ty)}Q{f((tx + ex) / 2)} {f(ty - h * 0.06)} {f(ex)} {f(ey)}', extra=f' stroke="#3f6b4c" stroke-width="{f(max(1.4, h * 0.045))}" stroke-linecap="round"')


def ribbon(s, text):
    s.rect(18, 18, 28 + len(text) * 8.7, 30, '#24342e', ' rx="5" opacity=".88"')
    s.text(30, 38, text, 13, '#f5f3eb', ' font-weight="700" letter-spacing=".08em"')


def house(s, x, y, w, h, wall, roof, door='#5b4434'):
    s.rect(x, y - h, w, h, wall)
    s.poly([(x - w * 0.08, y - h), (x + w / 2, y - h - h * 0.62), (x + w * 1.08, y - h)], roof)
    s.rect(x + w * 0.16, y - h * 0.62, w * 0.2, h * 0.26, '#e8e2c9')
    s.rect(x + w * 0.6, y - h * 0.5, w * 0.18, h * 0.5, door)


def car(s, x, y, w, col):
    s.rect(x, y - w * 0.28, w, w * 0.28, col, ' rx="2"')
    s.rect(x + w * 0.22, y - w * 0.46, w * 0.5, w * 0.2, col, ' rx="2"')
    s.rect(x + w * 0.27, y - w * 0.43, w * 0.4, w * 0.13, '#cfe1e3')
    s.circle(x + w * 0.22, y, w * 0.1, '#2b2b2b')
    s.circle(x + w * 0.78, y, w * 0.1, '#2b2b2b')


# ----------------------------------------------------------------------------------------------------------- Hill Valley

def hill_valley():
    random.seed(1955)
    s = Svg()
    s.defs.append('<linearGradient id="hvsky" x2="0" y2="1"><stop stop-color="#b9d3ce"/><stop offset="1" stop-color="#f4dfad"/></linearGradient>')
    s.defs.append('<linearGradient id="hvgrass" x2=".2" y2="1"><stop stop-color="#a8b87a"/><stop offset="1" stop-color="#637e51"/></linearGradient>')
    s.rect(0, 0, 1000, 600, 'url(#hvsky)')
    s.circle(820, 96, 44, '#f8e5b0')
    s.path('M0 250L120 140 250 220 380 120 520 215 660 130 820 205 1000 150V600H0Z', '#8fa898')
    s.path('M0 285Q180 200 360 262T720 236T1000 250V600H0Z', '#76937f')
    # Cedar Heights stepping up the hill on the right.
    s.path('M560 300Q760 170 1000 190V600H560Z', '#86a27a')
    walls = ['#f1e4c6', '#dfe9e1', '#f2d6c4', '#e4e0f0', '#f6edc8', '#d9e6ee']
    roofs = ['#8a4f3d', '#6d5a4e', '#5f6f7d', '#7b5b3c', '#9a6a45']
    for row in range(5):
        y0 = 300 - row * 24
        for k in range(9 - row):
            x = 600 + row * 30 + k * 44 + (row % 2) * 10
            yy = y0 + (x - 600) * -0.08
            house(s, x, yy, 26 - row * 2, 16 - row * 1.5, random.choice(walls), random.choice(roofs))
    # The water tower and a farm on the far hill.
    s.rect(140, 170, 4, 50, '#6c6a63')
    s.rect(160, 170, 4, 50, '#6c6a63')
    s.add('<ellipse cx="152" cy="166" rx="26" ry="16" fill="#b9c2c0"/>')
    s.poly([(126, 162), (152, 146), (178, 162)], '#97a3a1')
    # The freeway on its piers, sweeping across, with a ramp down to the town.
    s.path('M-20 300Q300 262 560 280T1020 250', extra=' stroke="#a7a295" stroke-width="20"')
    s.path('M-20 300Q300 262 560 280T1020 250', extra=' stroke="#c9c4b5" stroke-width="13"')
    s.path('M-20 300Q300 262 560 280T1020 250', extra=' stroke="#f7f2df" stroke-width="1.2" stroke-dasharray="10 9"')
    for x in range(20, 1000, 70):
        t = x / 1000
        y = 300 - 50 * t + 30 * math.sin(t * math.pi) * -0.3
        s.rect(x - 4, y + 8, 8, 40, '#9b968a')
    s.path('M420 276Q470 300 520 338', extra=' stroke="#c9c4b5" stroke-width="11"')
    for i, x in enumerate([60, 240, 410, 700, 880]):
        car(s, x, 290 - x * 0.04, 22, ['#b8473b', '#3f6e8f', '#e0b74a', '#5c8a5a', '#efe8d8'][i])
    # The monorail: a beam on slim pylons along the boulevard, a train on it.
    s.path('M0 372Q260 356 470 330T760 286', extra=' stroke="#e9e4d4" stroke-width="7"')
    for x in range(30, 760, 64):
        t = x / 760
        y = 372 - 86 * t + 10 * math.sin(t * math.pi)
        s.rect(x - 2.5, y + 4, 5, 64 - 40 * t, '#cfc9b8')
    s.path('M150 360Q205 352 262 348', extra=' stroke="#c64b36" stroke-width="15" stroke-linecap="round"')
    s.path('M162 356Q205 350 252 346', extra=' stroke="#f7efd9" stroke-width="3" stroke-dasharray="7 5"')
    s.path('M0 400Q500 340 1000 330V600H0Z', 'url(#hvgrass)')
    # Main Street: shops with awnings along the left.
    shop_cols = ['#e7d4b2', '#d7b9a3', '#c9d6c4', '#eadfc0', '#d4c7dd']
    awn = ['#b8473b', '#3f6e8f', '#5c8a5a', '#c08a3a', '#8a5a7a']
    for k in range(5):
        x = 20 + k * 66
        h = 58 + (k % 3) * 12
        s.rect(x, 452 - h, 60, h, shop_cols[k])
        s.rect(x, 452 - h, 60, 6, '#8d7f6c')
        s.poly([(x - 2, 452 - 30), (x + 62, 452 - 30), (x + 58, 452 - 20), (x + 2, 452 - 20)], awn[k])
        s.rect(x + 8, 452 - 18, 44, 18, '#cfe1e3')
        s.rect(x + 8, 452 - h + 14, 18, 14, '#efe6cc')
        s.rect(x + 34, 452 - h + 14, 18, 14, '#efe6cc')
    # The square: lawn, the courthouse with its clock tower, the bandstand, and the old cabin kept by the creek.
    s.add('<ellipse cx="610" cy="470" rx="250" ry="62" fill="#8fb06e"/>')
    creek = 'M1010 470C900 492 840 530 720 540S520 548 440 572S360 600 330 612'
    s.path(creek, extra=' stroke="#b8c5a1" stroke-width="40"')
    s.path(creek, extra=' stroke="#5c9da5" stroke-width="26"')
    s.path(creek, extra=' stroke="#b0d4ce" stroke-width="2" stroke-dasharray="22 14"')
    cx = 620
    s.rect(cx - 95, 352, 190, 80, '#efe6d0')
    s.poly([(cx - 105, 352), (cx, 318), (cx + 105, 352)], '#d9ccb0')
    for k in range(7):
        s.rect(cx - 80 + k * 26, 362, 8, 66, '#fbf6e8')
    s.rect(cx - 100, 428, 200, 8, '#d9ccb0')
    s.rect(cx - 22, 236, 44, 84, '#efe6d0')
    s.rect(cx - 26, 232, 52, 8, '#d9ccb0')
    s.circle(cx, 268, 15, '#fbf6e8', ' stroke="#6c6a63" stroke-width="2"')
    s.path(f'M{cx} 268L{cx} 258M{cx} 268L{cx + 8} 270', extra=' stroke="#3d3a33" stroke-width="2" stroke-linecap="round"')
    s.poly([(cx - 26, 232), (cx, 196), (cx + 26, 232)], '#7e8f86')
    # Bandstand.
    s.add('<ellipse cx="790" cy="452" rx="34" ry="9" fill="#d9ccb0"/>')
    for k in range(5):
        s.rect(764 + k * 12, 420, 3, 30, '#fbf6e8')
    s.poly([(756, 422), (790, 400), (824, 422)], '#b8473b')
    # The 1824 cabin, still standing.
    s.rect(452, 452, 70, 36, '#8b6544')
    for k in range(6):
        s.rect(452, 456 + k * 6, 70, 1.6, '#6b4c33')
    s.poly([(444, 452), (487, 424), (530, 452)], '#6a5442')
    s.rect(500, 466, 12, 22, '#4f3a2a')
    s.rect(462, 462, 14, 10, '#e8e2c9')
    s.rect(426, 496, 34, 14, '#f5f0dc', ' rx="2"')
    s.text(430, 506, '1824', 9, '#3d3a33', ' font-weight="700"')
    # Autumn trees round the square, and a few more.
    for x, y, sz, c in [(420, 470, 44, '#c8873d'), (700, 486, 40, '#b8562f'), (850, 470, 46, '#d39c43'), (560, 520, 34, '#c26a33'),
                        (940, 520, 50, '#8a9b4d'), (360, 510, 38, '#d39c43'), (900, 430, 30, '#b8562f'), (330, 452, 30, '#c8873d')]:
        tree(s, x, y, sz, c)
    for i, x in enumerate([60, 150, 250]):
        car(s, x, 476, 30, ['#3f6e8f', '#e0b74a', '#5c8a5a'][i])
    s.rect(0, 476, 360, 10, '#9a9688')
    ribbon(s, 'CONCEPT ART · NOT A SCREENSHOT')
    return s.out('Concept art: Hill Valley, where it is going',
                 'Concept art of Hill Valley ahead: the old 1824 cabin kept in the town square beside the courthouse, '
                 'Main Street shops, a monorail train on its beam, the freeway on piers and new houses climbing the hill')


# ------------------------------------------------------------------------------------------------------------ Los Angeles

def los_angeles():
    random.seed(2026)
    s = Svg()
    s.defs.append('<linearGradient id="lasky" x2="0" y2="1"><stop stop-color="#c9d7dc"/><stop offset=".65" stop-color="#f3d7b0"/><stop offset="1" stop-color="#f0c79a"/></linearGradient>')
    s.defs.append('<linearGradient id="laglass" x2="0" y2="1"><stop stop-color="#9fb8c4"/><stop offset="1" stop-color="#6f8d9c"/></linearGradient>')
    s.rect(0, 0, 1000, 600, 'url(#lasky)')
    s.circle(160, 150, 38, '#fbe6bd')
    # Mountains behind.
    s.path('M0 230L90 170 170 205 260 140 360 200 470 150 560 190 660 120 760 185 880 140 1000 190V600H0Z', '#9aa9b0')
    s.path('M0 262L120 222 240 250 400 210 560 248 720 214 860 240 1000 222V600H0Z', '#b3b9ad')
    # Downtown towers, centre right.
    towers = [(560, 120, 34), (600, 160, 30), (636, 96, 40), (684, 150, 28), (716, 182, 36), (760, 130, 30), (796, 196, 26),
              (528, 196, 28), (830, 220, 30)]
    for x, top, w in towers:
        s.rect(x, top, w, 330 - top, 'url(#laglass)')
        for yy in range(int(top) + 8, 326, 9):
            s.rect(x + 3, yy, w - 6, 2.2, '#d8e5ea', ' opacity=".55"')
    s.poly([(636, 96), (656, 64), (676, 96)], '#7f9aa7')  # a crowned tower
    s.rect(655, 52, 2, 14, '#7f9aa7')
    # A stepped civic tower with a pyramid top (an original design).
    s.rect(470, 210, 46, 120, '#ece4d2')
    s.rect(478, 176, 30, 36, '#ece4d2')
    s.rect(484, 156, 18, 22, '#ece4d2')
    s.poly([(484, 156), (493, 130), (502, 156)], '#cfc4ad')
    for yy in range(216, 326, 10):
        s.rect(474, yy, 38, 2, '#cfc4ad')
    # A tower going up, with a crane: the building tools.
    s.rect(880, 236, 40, 94, '#c9c3b6')
    for yy in range(240, 330, 12):
        s.rect(880, yy, 40, 2, '#8d877c')
    s.rect(910, 140, 4, 190, '#e0a43a')
    s.rect(866, 140, 110, 4, '#e0a43a')
    s.path('M975 144L975 196', extra=' stroke="#5b564c" stroke-width="1.4"')
    s.rect(966, 196, 18, 10, '#8d877c')
    # The hills on the left: a road cut into the slope in switchbacks, retaining walls, houses on terraces and stilts.
    s.path('M0 270Q90 200 200 230T400 300L420 600H0Z', '#9fae84')
    s.path('M0 300Q120 250 240 278T430 330L440 600H0Z', '#8aa074')
    sw = 'M20 420L250 300L70 330L300 250L130 262L330 224'
    s.path(sw, extra=' stroke="#cbbfa6" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"')
    s.path(sw, extra=' stroke="#8f8f8b" stroke-width="10" stroke-linejoin="round" stroke-linecap="round"')
    s.path(sw, extra=' stroke="#f1ead6" stroke-width="1" stroke-dasharray="6 6"')
    for (x, y) in [(110, 372), (180, 335), (150, 300), (230, 278), (210, 250), (270, 236)]:
        s.rect(x - 22, y + 6, 44, 6, '#b7aa90')  # retaining wall
        house(s, x - 14, y + 6, 26, 15, random.choice(['#f2ece0', '#e9e1f0', '#e6efe7', '#f6e3cf']), random.choice(['#6d5a4e', '#5f6f7d', '#8a4f3d']))
    for (x, y) in [(316, 300), (366, 314)]:  # on stilts over the slope
        s.rect(x - 2, y, 3, 26, '#8d877c')
        s.rect(x + 20, y, 3, 34, '#8d877c')
        house(s, x - 6, y, 32, 16, '#f2ece0', '#5f6f7d')
    # A viaduct across the canyon below.
    s.path('M300 360Q380 352 460 356', extra=' stroke="#c9c4b5" stroke-width="9"')
    for x in range(312, 460, 22):
        s.rect(x - 2, 360, 4, 46, '#b0aa9c')
    s.path('M290 410Q375 394 470 410', extra=' stroke="#b0aa9c" stroke-width="3"')
    # The freeway and an elevated Metro line in front of downtown.
    s.path('M380 372Q620 340 1000 352', extra=' stroke="#a7a295" stroke-width="22"')
    s.path('M380 372Q620 340 1000 352', extra=' stroke="#c4bfb0" stroke-width="15"')
    s.path('M380 372Q620 340 1000 352', extra=' stroke="#f7f2df" stroke-width="1.1" stroke-dasharray="10 9"')
    for i, x in enumerate(range(420, 980, 46)):
        car(s, x, 368 - (x - 380) * 0.02, 18, ['#b8473b', '#3f6e8f', '#e0b74a', '#5c8a5a', '#efe8d8', '#5a5a66'][i % 6])
    s.path('M440 330Q700 316 1000 318', extra=' stroke="#ded8c8" stroke-width="5"')
    s.path('M560 326Q640 320 720 318', extra=' stroke="#5f7f9a" stroke-width="11" stroke-linecap="round"')
    s.path('M572 323Q640 318 710 316', extra=' stroke="#f3e2a8" stroke-width="2.5" stroke-dasharray="6 5"')
    # The flats in front: a street grid with new zones being painted (the next tool), and a brush where it's being drawn.
    s.path('M0 420L1000 390V600H0Z', '#cfc6ad')
    rows = [(430, 34), (472, 40), (520, 46), (574, 52)]
    for ri, (y, hgt) in enumerate(rows):
        for k in range(12):
            x = -20 + k * 92 - ri * 14
            col = random.choice(['#efe7d6', '#e8dcc4', '#ded8cb', '#f1e9dd'])
            s.rect(x, y - 10 + (x * -0.02), 80, hgt * 0.7, col, ' rx="2"')
    zones = [((520, 426), 300, 50, '#5f9e5f', 'R'), ((210, 470), 260, 56, '#4f7fb0', 'C'), ((330, 528), 330, 58, '#d29a3a', 'I')]
    for (x, y), w, h, col, lab in zones:
        s.rect(x, y, w, h, col, ' opacity=".38" rx="3"')
        s.rect(x, y, w, h, 'none', f' stroke="{col}" stroke-width="2.5" stroke-dasharray="9 6" rx="3"')
        s.circle(x + 18, y + 18, 11, col)
        s.text(x + 13.5, y + 23, lab, 13, '#fffdf7', ' font-weight="800"')
    # Streets between the rows.
    for y in [414, 460, 506, 558]:
        s.path(f'M0 {y + 8}L1000 {y - 22}', extra=' stroke="#8f8f8b" stroke-width="6"')
    for x in range(40, 1000, 190):
        s.path(f'M{x} 600L{x + 70} 395', extra=' stroke="#8f8f8b" stroke-width="5"')
    # Palms along the boulevard.
    for x, y, h in [(30, 470, 70), (120, 462, 64), (370, 450, 60), (450, 444, 58), (960, 420, 66), (880, 428, 60)]:
        palm(s, x, y, h)
    # A tool card, the way the zone tool might look in the game (a mock-up, not the game's screen).
    s.rect(756, 470, 226, 112, '#24342e', ' rx="8" opacity=".9"')
    s.text(772, 494, 'ZONES  (mock-up)', 12, '#f2c4a6', ' font-weight="800" letter-spacing=".1em"')
    for i, (lab, col, word) in enumerate([('R', '#5f9e5f', 'Homes'), ('C', '#4f7fb0', 'Shops, offices'), ('I', '#d29a3a', 'Work yards')]):
        y = 512 + i * 22
        s.rect(772, y - 12, 16, 16, col, ' rx="3"')
        s.text(776, y + 1, lab, 11, '#fffdf7', ' font-weight="800"')
        s.text(796, y + 1, word, 12, '#f5f3eb')
    ribbon(s, 'CONCEPT ART · NOT A SCREENSHOT')
    return s.out('Concept art: Los Angeles, where it is going',
                 'Concept art of Los Angeles ahead: roads cut into the hills in switchbacks with houses on terraces and stilts, '
                 'a viaduct over a canyon, downtown towers with one going up under a crane, the freeway and an elevated Metro '
                 'line, and new zones being painted on the flats')


if __name__ == '__main__':
    open(f'{SITE}/art/hill-valley-ahead.svg', 'w').write(hill_valley())
    open(f'{SITE}/art/los-angeles-ahead.svg', 'w').write(los_angeles())
    print('wrote art/hill-valley-ahead.svg, art/los-angeles-ahead.svg')
