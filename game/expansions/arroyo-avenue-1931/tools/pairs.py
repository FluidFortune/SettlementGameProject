"""Sets each 1931 shot above the same camera's shot of today (shots_arroyo.gd makes both), each under its own caption.
The shots themselves are not touched.

    python3 pairs.py <shots folder> <out folder>
"""
import glob, os, re, sys
from PIL import Image, ImageDraw, ImageFont

src, out = sys.argv[1], sys.argv[2]
os.makedirs(out, exist_ok=True)
font = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 22)
small = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 18)
BAR = 44
for then in sorted(glob.glob(os.path.join(src, "arroyo_1931_*.png")), key=lambda f: int(re.search(r"_1931_(\d+)_", f).group(1))):
    name = re.search(r"arroyo_1931_(.*)\.png", then).group(1)
    now = os.path.join(src, "arroyo_today_%s.png" % name)
    if not os.path.exists(now): continue
    a, b = Image.open(then).convert("RGB"), Image.open(now).convert("RGB")
    W, H = a.size
    page = Image.new("RGB", (W, 2 * (H + BAR) + 30), (24, 30, 38)); d = ImageDraw.Draw(page)
    for k, (im, cap) in enumerate(((a, "About 1931: the test (roads from the County Surveyor's sheets; buildings dated 1931 or before; groves by rule)"),
                                   (b, "Today: the Los Angeles County scenario, from the same camera"))):
        y = k * (H + BAR)
        d.text((12, y + 9), cap, fill=(240, 240, 235), font=font if d.textlength(cap, font=font) < W - 24 else small)
        page.paste(im, (0, y + BAR))
    d.text((12, 2 * (H + BAR) + 5), "Screenshots from the game. Map data © OpenStreetMap contributors; heights USGS 3DEP.", fill=(170, 176, 182), font=small)
    f = os.path.join(out, "Arroyo_%s_1931_and_today.jpg" % name)
    page.save(f, quality=88); print(f)
