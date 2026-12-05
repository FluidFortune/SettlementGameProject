"""A postscript to step 53 (4 Dec 2026): the owner's "hydra", the cows in for the winter all on one spot by the barn, and
the fix, with a render. One-off and safe to run again. Then footer.py and check_site.py."""
import html, os
from PIL import Image

ROOT = '/home/claude/projectsettlement'
SHOTS_IN = '/root/.local/share/godot/app_userdata/Settlement/shots'
src = f'{SHOTS_IN}/barnyard_1_in_for_the_winter.png'
if os.path.exists(src):
    Image.open(src).convert('RGB').save(f'{ROOT}/shots/218_the_cows_at_the_barn.jpg', quality=85)

Q = ('"During the winter the cows became a hydra LMFAO! But seriously they were all standing on the same square and looked '
     'like one cow with multiple heads next to the barn."')
PS = (f'<section class="log-entry" id="since"><span class="meta">4 DECEMBER 2026 · FROM THE OWNER\'S GAME</span><h3>The hydra</h3>'
      f'<p>The owner, 4 December: {html.escape(Q, quote=False)} Every cow in for the winter or the night went to one spot by the barn. '
      'Now each has her own: in rows of five at the barn door, heads to it (behind the house without a barn); a family\'s cattle behind their cabin, '
      'clear of their haystack and garden.</p>'
      '<div class="shots"><figure><img src="../shots/218_the_cows_at_the_barn.jpg" alt="The Hales\' four cows side by side at the barn door in November" '
      'width="1280" height="720" loading="lazy"><figcaption>20 November 1827, played on from the end of the step 53 run: the Hales\' four cows in '
      'for the winter, Bessie, Ned, Brindle and Ivy, side by side at the barn door, the pigs at its end.</figcaption></figure></div>'
      '</section>')

p = f'{ROOT}/log/step-53.html'
s = open(p).read()
if 'id="since"' not in s:
    i = s.rindex('<nav class="pager"')
    s = s[:i] + PS + s[i:]
    open(p, 'w').write(s)
    print('postscript added')
else:
    print('already there')
