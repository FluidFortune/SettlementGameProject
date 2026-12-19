# Adds the maker line to every page's footer (owner, 29 Nov: Settlement is a FluidFortune Game Labs project).
# Run after any generator that rewrites pages.
import glob
ROOT='/home/claude/projectsettlement'
LINE='<span>A <a href="https://fluidfortune.com" style="color:#e6eadf">FluidFortune Game Labs</a> project</span>'
n=0
for f in glob.glob(f'{ROOT}/*.html')+glob.glob(f'{ROOT}/design/*.html')+glob.glob(f'{ROOT}/log/*.html')+glob.glob(f'{ROOT}/decisions/*.html'):
    s=open(f).read()
    if 'FluidFortune Game Labs' in s[s.rfind('<footer>'):]: continue  # only the footer counts
    assert s.count('</footer>')==1, f
    s=s.replace('</footer>', LINE+'</footer>'); open(f,'w').write(s); n+=1
css=f'{ROOT}/style.css'; c=open(css).read()
if 'footer{flex-wrap:wrap' not in c:
    c+='\nfooter{flex-wrap:wrap}\n'; open(css,'w').write(c)
print('footers', n)

# The Contents menu: The Many Lives of Thomas Hale after Design docs (owner, 30 Nov: "I cannot find the Thomas Hale stories in the contents").
import re as _re
k = 0
for f in glob.glob(f'{ROOT}/*.html')+glob.glob(f'{ROOT}/design/*.html')+glob.glob(f'{ROOT}/log/*.html')+glob.glob(f'{ROOT}/decisions/*.html'):
    s = open(f).read()
    if '</nav>' not in s or '>Thomas Hale</a>' in s[:s.find('</nav>') + 6]:
        continue
    pre = '' if f.count('/') == ROOT.count('/') + 1 else '../'
    here = f.endswith(('/design/thomas-hale.html',)) or _re.search(r'/design/thomas-hale-\d\.html$', f)
    s2 = _re.sub(r'(<nav id="nav"[^>]*>.*?<a href="(?:\.\./)?design\.html"[^>]*>Design docs</a>)',
                 lambda m: m.group(1) + f'<a href="{pre}design/thomas-hale.html"' + (' aria-current="true"' if here else '') + '>Thomas Hale</a>', s, count=1, flags=_re.S)
    if here:
        s2 = s2.replace(f'<a href="{pre}design.html" aria-current="true">Design docs</a>', f'<a href="{pre}design.html">Design docs</a>', 1)
    if s2 != s:
        open(f, 'w').write(s2); k += 1
print('nav links', k)

# The Contents menu: Where we're going after Roadmap (owner, 19 Dec: "Add a "where we're going" section").
w = 0
for f in glob.glob(f'{ROOT}/*.html')+glob.glob(f'{ROOT}/design/*.html')+glob.glob(f'{ROOT}/log/*.html')+glob.glob(f'{ROOT}/decisions/*.html'):
    s = open(f).read()
    if '</nav>' not in s or 'where-were-going.html"' in s[:s.find('</nav>') + 6]:
        continue
    pre = '' if f.count('/') == ROOT.count('/') + 1 else '../'
    s2 = _re.sub(r'(<nav id="nav"[^>]*>.*?<a href="(?:\.\./)?roadmap\.html"[^>]*>Roadmap</a>)',
                 lambda m: m.group(1) + f'<a href="{pre}where-were-going.html">Where we&#x27;re going</a>', s, count=1, flags=_re.S)
    if s2 != s:
        open(f, 'w').write(s2); w += 1
print('where-we-are-going links', w)
