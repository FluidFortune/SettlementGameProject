"""Styles for the Thinking Forward pages (appended once to style.css)."""
P = '/home/claude/projectsettlement/style.css'
CSS = """
/* Thinking Forward design document (30 Nov 2026) */
.dtf-toc{padding-left:20px}.dtf-toc li{margin:10px 0;line-height:1.5}
.dledger{list-style:none;padding:0;margin:12px 0 24px}.dledger li{margin:0 0 12px;font-size:14px;line-height:1.5}
.dledger a,.dhandoff p a,.dnote a{overflow-wrap:anywhere}
a.dref{text-decoration:none;font-size:.85em;white-space:nowrap}
"""
s = open(P).read()
if '/* Thinking Forward design document' not in s:
    open(P, 'w').write(s.rstrip() + '\n' + CSS)
print('ok')
