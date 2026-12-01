"""Check the site before publishing (CLAUDE.md): every page at desktop and tablet-portrait widths.

  python3 sitegen/check_site.py        (start `python3 -m http.server 8765` in the site folder first)

Static: balanced tags, every local link and anchor resolves, every image exists, one footer with the maker line.
In a browser at 534, 600, 800 and 1280 px: no sideways scrolling, no broken images, pagers and footers laid out,
and (at 600 px) no page longer than LONG screens of 960 px.
"""
import asyncio, glob, json, os, re, sys
from html.parser import HTMLParser

ROOT = '/home/claude/projectsettlement'
LONG = 9.0
VOID = {'img', 'br', 'hr', 'meta', 'link', 'input', 'source', 'col', 'wbr', 'progress'}
os.chdir(ROOT)
pages = sorted(glob.glob('*.html') + glob.glob('design/*.html') + glob.glob('log/*.html') + glob.glob('decisions/*.html'))
probs = []


class P(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.ids, self.hrefs, self.imgs, self.bad = [], set(), [], [], []

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if a.get('id'):
            if a['id'] in self.ids:
                self.bad.append(f'duplicate id {a["id"]}')
            self.ids.add(a['id'])
        if tag == 'a' and a.get('href'):
            self.hrefs.append(a['href'])
        if tag == 'img':
            self.imgs.append(a.get('src', ''))
            if 'alt' not in a:
                self.bad.append(f'img without alt {a.get("src")}')
        if tag not in VOID:
            self.stack.append(tag)

    def handle_endtag(self, tag):
        if tag in VOID:
            return
        if not self.stack or self.stack[-1] != tag:
            self.bad.append(f'unbalanced </{tag}> (open: {self.stack[-3:]})')
            if tag in self.stack:
                while self.stack and self.stack.pop() != tag:
                    pass
        else:
            self.stack.pop()


parsed = {}
for f in pages:
    s = open(f).read()
    p = P()
    p.feed(s)
    if p.stack:
        p.bad.append(f'unclosed {p.stack}')
    if s.count('<footer>') != 1 or 'FluidFortune Game Labs' not in s[s.rfind('<footer>'):]:
        p.bad.append('footer / maker line')
    if '>Thomas Hale</a>' not in s[:s.find('</nav>') + 6]:
        p.bad.append('no Thomas Hale link in the menu')
    parsed[f] = p
    for b in p.bad:
        probs.append((f, b))
for f, p in parsed.items():
    here = os.path.dirname(f)
    for h in p.hrefs:
        if h.startswith(('http:', 'https:', 'mailto:')):
            continue
        path, _, frag = h.partition('#')
        target = os.path.normpath(os.path.join(here, path)) if path else f
        if not os.path.exists(target):
            probs.append((f, f'broken link {h}'))
        elif frag and target in parsed and frag not in parsed[target].ids:
            # an anchor that moved is fine if the target's map sends it on
            m = re.search(r'id="moved">(.*?)</script>', open(target).read(), re.S)
            if not (m and frag in json.loads(m.group(1))):
                probs.append((f, f'missing anchor {h}'))
            else:
                probs.append((f, f'link to a moved anchor, not repointed: {h}'))
    for i in p.imgs:
        if not i.startswith('http') and not os.path.exists(os.path.normpath(os.path.join(here, i))):
            probs.append((f, f'missing image {i}'))
print(len(pages), 'pages; static problems:', len(probs))

JS = '''()=>{const o=[];
 if(document.documentElement.scrollWidth>innerWidth+1)o.push('sideways scroll '+document.documentElement.scrollWidth);
 document.querySelectorAll('img').forEach(i=>{if(i.complete&&i.naturalWidth===0)o.push('broken image '+i.src)});
 document.querySelectorAll('.pager').forEach(p=>{const a=[...p.children];for(let i=1;i<a.length;i++){const r1=a[i-1].getBoundingClientRect(),r2=a[i].getBoundingClientRect();if(r1.right>r2.left+1&&r1.bottom>r2.top+1&&r2.bottom>r1.top+1)o.push('pager overlap')}
   if(p.closest('strong,b'))o.push('bold leak into pager')});
 const f=document.querySelector('footer');if(f&&getComputedStyle(f).display!=='none'){if(f.scrollWidth>f.clientWidth+1)o.push('footer overflow');if(f.closest('strong,b'))o.push('bold leak into footer')}
 return [o, document.documentElement.scrollHeight]}'''


async def main():
    from playwright.async_api import async_playwright
    async with async_playwright() as p:
        b = await p.chromium.launch(executable_path='/usr/bin/google-chrome')
        tall = []
        for w in [534, 600, 800, 1280]:
            pg = await b.new_page(viewport={'width': w, 'height': 960})
            for f in pages:
                await pg.goto(f'http://localhost:8765/{f}')
                await pg.wait_for_load_state('load')
                r, h = await pg.evaluate(JS)
                for x in r:
                    probs.append((f, f'{w}px: {x}'))
                if w == 600:
                    tall.append((h / 960, f))
            await pg.close()
        await b.close()
    tall.sort(reverse=True)
    print('longest at 600 px:', ', '.join(f'{f} {h:.1f}' for h, f in tall[:5]))
    for h, f in tall:
        if h > LONG:
            probs.append((f, f'{h:.1f} screens long at 600 px'))
asyncio.run(main())
for f, b in probs:
    print('  ', f, '|', b)
print('problems:', len(probs))
sys.exit(1 if probs else 0)
