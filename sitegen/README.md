# sitegen: the scripts that write the website

The design journal (FluidFortune/projectsettlement, mirrored in `website/`) is written by these scripts. They were
kept outside any repository until 1 December 2026; they are here so the next session can run them.

They are working tools, not a library. Paths are fixed (`/home/claude/projectsettlement` for the site, this folder at
`/home/claude/sitegen`), and the design documents they read are the owner's PDFs, which are not in this repo: a
generator can only be run again in a session that has its PDF.

## What writes what

| Script | Writes | Reads |
| --- | --- | --- |
| `decisions.py` | `decisions.html` (index, open questions) and `decisions/<group>.html` | its own list of decisions: add new ones here |
| `design_extra.py` | `design.html`, `design-tracker.html`, `design/first-agreement.html` | its own tracker list (`TRACK`) and `design.py` |
| `design.py` | `design/handoff*.html` | the design handoff PDF |
| `early_game.py` | `design/early-game*.html` | the Early-Game Expansion PDF |
| `thinking_forward.py` (runs `tf_early_routes.py`, `tf_new_sections.py`) | `design/thinking-forward*.html` | the transportation PDFs, `tf_commons.json`, `plates.py` |
| `water.py` (`water_parse.py`, `plates.py`) | `design/water*.html` | the water PDF and `water_img/` (the outside images, fetched 1 Dec 2026) |
| `thomas_hale.py` | `design/thomas-hale*.html` | the Thomas Hale PDF |
| `plan_1828.py` | `design/plan-1828.html`, `design/plan-1828-2.html`, `design/plan-1828-3.html`; its block in `style.css` | `game/docs/plan-1828-the-country.md` in this repo (so it can be run again in any session); the sketch map is drawn in the script |
| `plan_director.py` | `design/plan-the-director.html`, `design/plan-the-director-2.html` | `game/docs/plan-the-director.md` in this repo (so it can be run again in any session); its styles are the ones `plan_1828.py` put in `style.css` |
| `paginate.py` | chapter pages for long parts; repoints links to moved anchors | the pages above (needs the local server on :8765) |
| `split_roadmap.py` | one-time split of `roadmap.html` into three (done) | |
| `where_going.py` | `where-were-going.html`; its card on the home page and its line on the roadmap; its block at the end of `style.css` | its own lists of screenshots and stops on the road |
| `where_going_art.py` | `art/hill-valley-ahead.svg`, `art/los-angeles-ahead.svg` (concept art, labelled on the picture) | |
| `highlight_video.py` | `video/highlights.mp4` and its title cards | the recordings from `tour_larkin.gd` and `tour_la.gd` in `/tmp/vid` (see their headers) |
| `split_logs.py` | `buildlog-earlier.html` and `fieldnotes-earlier.html` (steps 1 to 30, moved off the two first pages on 24 Dec 2026, when they passed nine screens); the counts of checks on both first pages | the two pages themselves; one-off, safe to run again |
| `footer.py` | the maker line and the Thomas Hale menu link on every page | |
| `check_site.py` | nothing: the check before publishing | every page, in a browser at 534, 600, 800 and 1280 px |
| `stepNN.py`, `stepNN_pages.py` | one build step each: its page, cards, field notes | kept as the record of how each step page was made; not meant to be run again |

## Order

    cd <site> && python3 -m http.server 8765 &
    python3 sitegen/<generators that need to run>
    python3 sitegen/paginate.py
    python3 sitegen/footer.py
    python3 sitegen/check_site.py        # must end "problems: 0"

A page a generator has just rewritten is whole again, so `paginate.py` must follow it. Hand-kept pages (the roadmap
pages, the vision, systems and technical pages, the step pages once written) are edited directly.
