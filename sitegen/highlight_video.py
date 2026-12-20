#!/usr/bin/env python3
"""Cuts the three-minute highlight for where-were-going.html from the two recordings (19 Dec 2026).

The recordings come from the game: tour_larkin.gd and tour_la.gd run under Godot's movie maker (see each script's header)
write /tmp/vid/hv.avi and /tmp/vid/la.avi, and print "CLIP <n> <name> <first> ..." lines (logs /tmp/vid/hv.log, la.log)
saying which frames each clip's drive occupies after the settling frames. This script cuts those frames out, puts title
cards between the parts and short cross-fades between clips, and writes video/highlights.mp4 and its poster into the
site. Nothing is drawn on the game's frames.

    python3 highlight_video.py [site]
"""
import os
import re
import subprocess
import sys

from PIL import Image, ImageDraw, ImageFont

SITE = next((a for a in sys.argv[1:] if not a.startswith('--')), '/home/claude/projectsettlement')
WORK = '/tmp/vid'
FPS = 30
FADE = 0.4
W, H = 1280, 720
SERIF = '/usr/share/fonts/truetype/liberation/LiberationSerif-Regular.ttf'
SANS_B = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
SANS = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
TRIM_HEAD = 0.5  # seconds off the start of each drive, to bring the whole to about three minutes
# Where a clip's camera went through a street tree's canopy (the frame filled with green; found by looking at every frame),
# the clip starts after the last time it does: (frame to start at) for these recordings of 19 Dec.
START_AT = {'hollywood_boulevard': 348, 'wilshire_koreatown': 1399}
# Left out: on the coast highway the camera runs through the median's trees and, at the end, into the ground at the map's
# edge. (The Vincent Thomas Bridge was left out of the first cut: its model stood above the map's road. Mended, 19 Dec.)
DROP = {'pacific_coast_highway'}


def card(path, eyebrow, title, sub):
    im = Image.new('RGB', (W, H), '#24342e')
    d = ImageDraw.Draw(im)
    fe = ImageFont.truetype(SANS_B, 22)
    ft = ImageFont.truetype(SERIF, 74)
    fs = ImageFont.truetype(SANS, 26)
    x = 120
    y = 210
    cx = x
    for ch in eyebrow.upper():
        d.text((cx, y), ch, font=fe, fill='#f2c4a6')
        cx += d.textlength(ch, font=fe) + 4
    y += 58
    for line in title.split('\n'):
        d.text((x, y), line, font=ft, fill='#f5f3eb')
        y += 84
    d.rectangle([x, y + 14, x + 90, y + 18], fill='#c87547')
    y += 44
    for line in sub.split('\n'):
        d.text((x, y), line, font=fs, fill='#c9d3c8')
        y += 38
    d.text((W - 120 - d.textlength('◈ SETTLEMENT', font=fe), H - 70), '◈ SETTLEMENT', font=fe, fill='#8fa598')
    im.save(path)


def clips(log):
    """[(name, first, last)] from a tour's log."""
    starts, out = {}, []
    for line in open(log):
        m = re.match(r'CLIP (\d+) (\S+) (\d+) (\d+)', line)  # LA: CLIP n name first last
        if m:
            out.append((m.group(2), int(m.group(3)), int(m.group(4))))
            continue
        m = re.match(r'CLIP (\d+) (\S+) END (\d+)', line)  # Hill Valley: a start line, then an END line
        if m:
            out.append((m.group(2), starts[m.group(2)], int(m.group(3))))
            continue
        m = re.match(r'CLIP (\d+) (\S+) (\d+)\s*$', line)
        if m:
            starts[m.group(2)] = int(m.group(3))
    return out


def run(cmd):
    print(' '.join(cmd[:6]), '...')
    subprocess.run(cmd, check=True)


def main():
    os.makedirs(f'{SITE}/video', exist_ok=True)
    parts = []  # (file, seconds)
    cards = [
        ('c0', 'Settlement · Where we\'re going', 'Two places\ndown the road', 'Hill Valley, 1955  ·  Los Angeles, today\nDriven in the game, December 2026', 4.0),
        ('c1', 'Scenario · prototype', 'Hill Valley, 1955', 'A town of the fifties: the square, Main Street,\nCedar Heights, the freeway and the monorail', 2.6),
        ('c2', 'Scenario · prototype', 'Los Angeles, today', 'The whole region at real scale, from Griffith Park\nto the harbour and the coast', 2.6),
        ('c3', 'Where we\'re going', 'From a house by a creek\nto a town, and a city.', 'settlementproject.fluidfortune.com\nA FluidFortune Game Labs project', 4.0),
    ]
    made = {}
    for key, eb, t, sub, secs in cards:
        png = f'{WORK}/{key}.png'
        card(png, eb, t, sub)
        mp4 = f'{WORK}/{key}.mp4'
        run(['ffmpeg', '-v', 'error', '-y', '-loop', '1', '-framerate', str(FPS), '-t', str(secs), '-i', png,
             '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '14', '-pix_fmt', 'yuv420p', mp4])
        made[key] = (mp4, secs)
    seq = [made['c0'], made['c1']]
    # Hill Valley came in two recordings (the ramp was filmed afterwards); the clips go in this order.
    order = ['the_square', 'main_street', 'up_the_ramp', 'the_freeway_and_the_monorail', 'cedar_heights', 'the_square_at_night']
    hv = [('hv', c) for c in clips(f'{WORK}/hv.log')]
    if os.path.exists(f'{WORK}/hv2.log'):
        hv += [('hv2', c) for c in clips(f'{WORK}/hv2.log')]
    hv.sort(key=lambda sc: order.index(sc[1][0]) if sc[1][0] in order else 99)
    # Los Angeles came in two recordings too (the 101 and the coast highway were filmed afterwards).
    la_order = ['griffith_park_to_downtown', 'hollywood_boulevard', 'the_101_through_hollywood', 'sunset_strip', 'wilshire_koreatown',
                'broadway_banners', 'sixth_street_viaduct', 'the_110_into_downtown', 'vincent_thomas_bridge', 'palos_verdes_drive',
                'pacific_coast_highway', 'ocean_avenue_santa_monica']
    # A clip filmed again in a later recording replaces the earlier one (la3: the Sixth Street Viaduct and the Vincent
    # Thomas Bridge again, 19 Dec, after the bridges were mended; la4: the Vincent Thomas Bridge once more, its towers
    # set on the road's line).
    latest = {}
    for src in ('la', 'la2', 'la3', 'la4'):
        if os.path.exists(f'{WORK}/{src}.log'):
            for c in clips(f'{WORK}/{src}.log'):
                latest[c[0]] = (src, c)
    la = [sc for sc in latest.values() if sc[1][0] not in DROP]
    la.sort(key=lambda sc: la_order.index(sc[1][0]) if sc[1][0] in la_order else 99)
    for part in (hv, la):
        if part is la:
            seq.append(made['c2'])
        for i, (src, (name, first, last)) in enumerate(part):
            a = first + 3 + (0 if name in ('the_square', 'griffith_park_to_downtown') else int(TRIM_HEAD * FPS))
            a = max(a, START_AT.get(name, 0)) if src == 'la' else a  # the frame numbers are la.avi's
            b = last - 2
            out = f'{WORK}/{src}_{i:02d}_{name}_{a}_{b}.mp4'
            if os.path.exists(out) and os.path.getmtime(out) > os.path.getmtime(f'{WORK}/{src}.avi'):
                seq.append((out, (b - a + 1) / FPS))
                continue
            run(['ffmpeg', '-v', 'error', '-y', '-i', f'{WORK}/{src}.avi', '-vf',
                 f"select='between(n\\,{a}\\,{b})',setpts=N/{FPS}/TB,format=yuv420p", '-r', str(FPS),
                 '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '14', out])
            seq.append((out, (b - a + 1) / FPS))
    seq.append(made['c3'])
    if '--parts' in sys.argv:
        return
    # Cross-fade the parts into one.
    inputs, filt, last, t = [], [], '0:v', seq[0][1]
    for f, _ in seq:
        inputs += ['-i', f]
    for k in range(1, len(seq)):
        off = t - FADE
        lab = f'v{k}'
        filt.append(f'[{last}][{k}:v]xfade=transition=fade:duration={FADE}:offset={off:.3f}[{lab}]')
        last = lab
        t = off + seq[k][1]
    print('total %.1f s' % t)
    out = f'{SITE}/video/highlights.mp4'
    run(['ffmpeg', '-v', 'error', '-y'] + inputs + ['-filter_complex', ';'.join(filt), '-map', f'[{last}]',
         '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '29', '-pix_fmt', 'yuv420p', '-movflags', '+faststart', out])
    print(out, os.path.getsize(out) // 1024, 'KB')
    at = next((float(a.split('=')[1]) for a in sys.argv if a.startswith('--poster=')), 150.0)
    run(['ffmpeg', '-v', 'error', '-y', '-ss', str(at), '-i', out, '-frames:v', '1', '-q:v', '3', f'{SITE}/video/highlights-poster.jpg'])


if __name__ == '__main__':
    main()
