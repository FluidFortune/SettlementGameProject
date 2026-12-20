#!/usr/bin/env python3
"""where-were-going.html: the "Where we're going" page (owner, 19 Dec 2026).

"Add a "where we're going" section with mock ups of Hill Valley and Los Angeles along with our drivable path."
"Put it live to the website. Include screen shots and a 3 minute highlight video of driving around the scenarios."

The page: the highlight video (recorded from the game), screenshots from the game, concept art of where each scenario is
heading (art/*-ahead.svg, from where_going_art.py, labelled on the image and in the caption), and the road ahead drawn as
a road. Also links it from the home page and the roadmap. Run footer.py afterwards (it adds the menu link), then
check_site.py.
"""
import html
import re
import sys

ROOT = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/projectsettlement'
NAV = [('index.html', 'Home'), ('vision.html', 'Vision'), ('systems.html', 'Systems'), ('technical.html', 'Technical'),
       ('roadmap.html', 'Roadmap'), ('where-were-going.html', "Where we're going"), ('design.html', 'Design docs'),
       ('design/thomas-hale.html', 'Thomas Hale'), ('decisions.html', 'Decisions'), ('buildlog.html', 'Build log'),
       ('fieldnotes.html', 'Field notes')]
E = html.escape

# Screenshots: [file in shots/ahead/, alt, caption]. All rendered from the game (Xvfb + OpenGL).
HV_SHOTS = [
    ('hv_interchange_and_traffic.jpg', 'Hill Valley: the freeway interchange with traffic on the deck and the ramps',
     'The interchange the player laid out: ramps placed by hand, cars merging onto the deck.'),
    ('hv_monorail_onto_the_freeway.jpg', 'Hill Valley: a monorail line running from the boulevard up onto the freeway',
     'One monorail line from the boulevard up onto the freeway, with its stations.'),
    ('hv_square_at_night.jpg', 'Hill Valley: Founders\' Square at night with the courthouse and shop lights',
     'Founders\' Square at night.'),
    ('hv_coming_down_and_scaffolding_up.jpg', 'Hill Valley: a house being taken down beside a shop under scaffolding',
     'The new building tools (19 Dec): a house coming down, the shop next door under scaffolding.'),
]
LA_SHOTS = [
    ('la_the_whole_county.jpg', 'Los Angeles County from high above: the coast from Malibu to Long Beach, the San Gabriel Mountains, the Antelope Valley beyond them, and Santa Catalina Island out at sea',
     'The whole county from 135 km up (20 Dec): the Antelope Valley, the mountains, the basin, the coast and Catalina.'),
    ('la_griffith_park_to_downtown.jpg', 'Los Angeles: the hills above Los Feliz with the city and downtown beyond',
     'From the hills above Los Feliz towards downtown: the city at real scale, from the map and the survey.'),
    ('la_hollywood_boulevard.jpg', 'Los Angeles: driving along Hollywood Boulevard',
     'At the wheel on Hollywood Boulevard, in the traffic.'),
    ('la_sixth_street_viaduct.jpg', 'Los Angeles: driving onto the Sixth Street Viaduct, its white arches ahead',
     'Onto the Sixth Street Viaduct, its arches ahead (rebuilt 19 Dec: a solid deck, ten pairs of arches, Y-shaped bents).'),
    ('la_building_in_koreatown.jpg', 'Los Angeles: crews building in Koreatown, a tower going up under a crane',
     'The new building tools (19 Dec): crews at work in Koreatown, a tower going up.'),
    ('la_avalon_on_catalina.jpg', 'Avalon on Santa Catalina Island: the town round its bay, the island\'s hills behind and the coast road',
     'Avalon on Catalina, 35 km out to sea: the islands are in the county too.'),
]

ROAD = [
    # (when, title, text, state, link)
    ('1824', 'A house by a creek', 'The game begins: the Hales, their animals, a creek that floods, one year of seasons at a time.', 'built', 'log/step-01.html'),
    ('1827', 'A valley of ten households', 'Neighbors, trading, hay, a store, a school, and a summer pasture on the high ground. This is where the game stands.', 'here', 'log/step-53.html'),
    ('Next', 'The adjacent land', 'From about 1828: pasture first, farmland later, and where exploring beyond the valley starts.', 'next', 'decisions/the-land-and-the-water.html'),
    ('Planned', 'A region of zones', 'Land in squares a few kilometres across: the one you are in runs in full, the rest in summary. It is the plan for the adjacent land, and the first thing a town needs.', 'planned', 'roadmap-forward.html'),
    ('Planned', 'An era layer', 'Rules and building kits by year, so 1827 keeps cabins and hay while 1955 has paved streets, electric light, telephone poles and a water tower.', 'planned', ''),
    ('Built ahead', 'Hill Valley, 1955', 'A town built ahead of the game as a prototype: roads at any angle, zones, a freeway with ramps, a monorail, crews who build, a car to drive, and taking down, renovating and rebuilding.', 'ahead', '#hill-valley'),
    ('Built ahead', 'Los Angeles, today', 'The whole of Los Angeles County at real scale, the Antelope Valley to Long Beach and out to Catalina: 3.6 million cars, the Metro, a car to drive, and crews to take down, renovate and rebuild.', 'ahead', '#los-angeles'),
    ('Next there', 'Roads and zones in Los Angeles', 'New streets and freeways, and zoning, as Hill Valley has them.', 'next', ''),
    ('Then', 'Building on the hills', 'Roads held to a real grade, cut into hillsides, built on fill or carried on viaducts, and houses on the slopes.', 'next', ''),
    ('Later', 'The long game', 'Following the building of a place rather than one family, with its real history and the paths it didn\'t take: the owner\'s Los Angeles of railways is one of them.', 'later', ''),
]
STATE = {'built': ('done', 'Playable'), 'here': ('done', 'You are here'), 'next': ('next', 'Next'),
         'planned': ('todo', 'Planned'), 'ahead': ('part', 'Prototype'), 'later': ('todo', 'Later')}

CSS = """
/* where-were-going.html (19 Dec 2026) */
.wg-video{margin:18px 0 8px}.wg-video video{width:100%;height:auto;display:block;border-radius:10px;background:#111;border:1px solid var(--line)}
.wg-shots{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px;margin:14px 0}.wg-shots figure{margin:0}
.wg-shots figcaption{font-size:12.5px;line-height:1.45}
.wg-concept{margin:22px 0;background:var(--white);border:1px solid var(--line);border-radius:12px;padding:12px}
.wg-concept img{display:block;width:100%;height:auto;border-radius:8px}.wg-concept figcaption{font-size:13px;margin-top:8px}
.wg-concept .tagline{display:inline-block;font-size:11px;font-weight:800;letter-spacing:.12em;text-transform:uppercase;color:#fff;background:var(--accent);border-radius:4px;padding:1px 7px;margin-right:6px}
.wg-next{margin:8px 0 0;padding-left:20px}.wg-next li{margin:4px 0}
.road{position:relative;list-style:none;margin:24px 0;padding:0 0 0 74px}
.road li{position:relative;margin:0 0 14px;background:var(--white);border:1px solid var(--line);border-radius:10px;padding:11px 14px}
.road .seg{position:absolute;left:-57px;top:-16px;bottom:-1px;width:36px;background:#4a4f4c}
.road .seg:after{content:"";position:absolute;left:17px;top:4px;bottom:4px;width:2px;background:repeating-linear-gradient(#f2e6b8 0 12px,transparent 12px 22px)}
.road li:first-child .seg{top:0;border-radius:18px 18px 0 0}.road li:last-child .seg{bottom:0;border-radius:0 0 18px 18px}
.road li.next .seg,.road li.planned .seg,.road li.later .seg{background:#ddd3bb;border-left:2px dashed #a99a7a;border-right:2px dashed #a99a7a;width:36px}
.road li.next .seg:after,.road li.planned .seg:after,.road li.later .seg:after{display:none}
.road li:before{content:"";position:absolute;left:-55px;top:14px;width:24px;height:24px;border-radius:50%;background:#f5f3eb;border:4px solid #4a4f4c;z-index:1}
.road li.built:before,.road li.here:before{background:var(--green)}.road li.ahead:before{background:#d39c43}
.road li.next:before{background:#f2c4a6;border-color:#a99a7a}.road li.planned:before,.road li.later:before{border-color:#a99a7a}
.road li.planned,.road li.later{border-style:dashed;background:transparent}
.road li.here{border:2px solid var(--green)}.road li.here:after{content:"🚗";position:absolute;left:-52px;top:44px;font-size:18px;z-index:2}
.road-key{font-size:13px;color:var(--muted);margin:-8px 0 0}.road-key i{display:inline-block;width:22px;height:10px;border-radius:3px;vertical-align:0;margin:0 5px 0 0}
.road .when{display:block;font-size:11px;font-weight:800;letter-spacing:.14em;text-transform:uppercase;color:#92502f}
.road strong{font-size:17px}.road p{margin:4px 0 0;color:var(--muted);font-size:14.5px;line-height:1.5}
.road .badge{margin-left:6px;vertical-align:2px}
.wg-card{display:grid;grid-template-columns:1.2fr 1fr;gap:20px;align-items:center;background:var(--white);border:1px solid var(--line);border-radius:12px;padding:14px;text-decoration:none;color:var(--ink);margin:12px 0 26px}
.wg-card:hover{border-color:var(--green);box-shadow:0 4px 18px rgba(36,79,64,.12)}.wg-card img{width:100%;height:auto;display:block;border-radius:8px}
.wg-card strong{display:block;font:600 24px/1.2 Georgia,serif;margin:4px 0 6px}.wg-card span{display:block;color:var(--muted);font-size:14.5px}
@media(max-width:700px){.wg-card{grid-template-columns:1fr}}
@media(max-width:480px){.wg-shots{grid-template-columns:1fr}}
"""


def page(title, desc, body):
    nav = ''.join(f'<a href="{h}"{" aria-current=\"true\"" if h == "where-were-going.html" else ""}>{E(t)}</a>' for h, t in NAV)
    return ('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">'
            f'<meta name="description" content="{E(desc)}"><title>{E(title)}</title><link rel="stylesheet" href="style.css"></head>'
            '<body><a class="skip" href="#main">Skip to content</a><header class="top"><a class="brand" href="index.html"><span class="mark">◈</span> SETTLEMENT <small>DESIGN JOURNAL</small></a>'
            f'<button id="menu" aria-expanded="false" aria-controls="nav">Contents ☰</button><nav id="nav" aria-label="Contents">{nav}</nav></header>'
            f'<main id="main">{body}</main><footer><span>SETTLEMENT / Where we\'re going</span><span>Screenshots and the video are from the game. '
            'The two pictures marked concept art are illustrations of plans, not screenshots.</span></footer><script src="script.js" defer></script></body></html>')


def shots(lst):
    out = ''
    for f, alt, cap in lst:
        out += (f'<figure><a href="shots/ahead/{f}"><img src="shots/ahead/{f}" alt="{E(alt)}" width="1280" height="720" loading="lazy"></a>'
                f'<figcaption>{E(cap)}</figcaption></figure>')
    return f'<div class="wg-shots">{out}</div>'


def road():
    out = ''
    for when, title, text, state, link in ROAD:
        cls, lab = STATE[state]
        t = f'<a href="{link}">{E(title)}</a>' if link else E(title)
        out += f'<li class="{state}"><i class="seg" aria-hidden="true"></i><span class="when">{E(when)}</span><strong>{t}</strong><span class="badge {cls}">{lab}</span><p>{E(text)}</p></li>'
    key = ('<p class="road-key"><i style="background:#4a4f4c"></i>paved: built &nbsp; '
           '<i style="background:#ddd3bb;border:1px dashed #a99a7a"></i>gravel: still to build</p>')
    return f'<ol class="road" aria-label="The road ahead, from the first house to the city">{out}</ol>' + key


def body():
    b = '<section class="section"><p class="eyebrow">Where we\'re going · December 2026</p>'
    b += '<h2>From a house by a creek to a town, and a city.</h2>'
    b += ('<p class="lead">The game in the <a href="buildlog.html">build log</a> starts in 1824 with one household. Two scenarios '
          'have been built ahead of it: <a href="#hill-valley">Hill Valley</a>, a town in 1955, and <a href="#los-angeles">Los Angeles</a> '
          'as it is today. They are where the settlement is heading, built early so the tools a town and a city need (roads, zones, '
          'freeways, crews, a car to drive) can be tried at full size. Neither is part of the 1824 game yet: each runs as a scene of '
          'its own, with its own save.</p>')
    b += '<h3 id="video">Driving around both: a three-minute highlight</h3>'
    b += ('<figure class="wg-video"><video controls preload="none" playsinline poster="video/highlights-poster.jpg" '
          'width="1280" height="720"><source src="video/highlights.mp4" type="video/mp4">'
          'Your browser can\'t play this video. <a href="video/highlights.mp4">Download it</a> (MP4).</video>'
          '<figcaption>Recorded from the game on 19 December 2026 with Godot\'s movie maker: 1280 × 720, 30 frames a second, '
          'drawn in software on a server. The car is steered by a script along real roads instead of by the keys; the towns, '
          'the traffic, the trains, the signals and the light are the game\'s own, running as they do in play, and the '
          'readouts at the top are the game\'s. In Los Angeles the car passes through the traffic, as it does in play: the city\'s '
          'cars don\'t yet see yours. To film on a slow machine, Los Angeles drew fewer squares in full detail and '
          'two shadow splits instead of four. The Sixth Street Viaduct and the Vincent Thomas Bridge were filmed again on 19 '
          'December after their bridges were mended (the bridge\'s towers now stand either side of the road). Title cards are added between the clips; nothing is painted on the game\'s '
          'frames. <a href="video/highlights.mp4">Open the video on its own</a>.</figcaption></figure>')
    b += '</section>'
    # Hill Valley.
    b += '<section class="section" id="hill-valley"><p class="eyebrow">Scenario · Prototype</p><h2>Hill Valley, 1955</h2>'
    b += ('<p>An American town of the 1950s, Larkin Hollow, in nine squares: a square with a courthouse and the old cabin by the '
          'creek, Main Street, two neighbourhoods and a new one, Cedar Heights, that builds itself out lot by lot. The player lays '
          'roads at any angle, zones land, puts a freeway on piers with ramps placed by hand, runs a monorail up a boulevard and '
          'onto the freeway, and, since 19 December, takes buildings down, renovates them and rebuilds. Nothing appears at '
          'once: crews build it in stages, weekdays seven to four. The Kettle, the town\'s odd car, can be driven anywhere, up the '
          'ramps and along the deck.</p>')
    b += '<h3>In the game now</h3>' + shots(HV_SHOTS)
    b += ('<figure class="wg-concept"><img src="art/hill-valley-ahead.svg" alt="Concept art of Hill Valley ahead: the 1824 cabin kept '
          'in the town square beside the courthouse, Main Street shops, a monorail train, the freeway on piers and new houses '
          'climbing the hill" width="1000" height="600"><figcaption><span class="tagline">Concept art</span>Where it\'s going: the '
          'same valley, grown. The game\'s 1824 cabin still standing in the square of the 1955 town, the freeway and the monorail '
          'at its edge, new streets up the hill. An illustration of the plan, not a screenshot.</figcaption></figure>')
    b += ('<p><strong>Where it\'s going.</strong> Hill Valley is to be folded into the game, not left beside it:</p>'
          '<ul class="wg-next"><li>a region of zones, so the valley can grow past its first square;</li>'
          '<li>an era layer, so the same place can be 1827 and, a century and more later, 1955;</li>'
          '<li>a way to reach it: a scenario to load, or the long game\'s own growth.</li></ul></section>')
    # Los Angeles.
    b += '<section class="section" id="los-angeles"><p class="eyebrow">Scenario · Prototype</p><h2>Los Angeles, today</h2>'
    b += ('<p>The whole of Los Angeles County at its real size, built from OpenStreetMap and the USGS elevation survey: the '
          'Antelope Valley and the Santa Clarita Valley, the San Gabriel Mountains to Mount Baldy, the San Fernando and San '
          'Gabriel Valleys, the city, Malibu and the beach cities, Long Beach and the ports, and the islands of Santa Catalina '
          'and San Clemente. Every street, freeway and bridge (471,012 roads), 3.06 million buildings from the map, the hills '
          'and mountains where they are, the landmarks, the Metro\'s lines and trains, and 3.6 million cars at a busy '
          'afternoon\'s density, driven within a few kilometres of where you are. Only what\'s near you is drawn in full, '
          'square by square; the rest of the county stays in view, coarser. Until 20 December it was Santa Monica to Long '
          'Beach (the owner, that day: "Let\'s do the full thing."). Since 19 December it has a running clock and twelve crews: '
          'pick a building or an area, take it down, renovate it, rebuild on its lot, from houses to a tower on a podium, or a '
          'park.</p>')
    b += '<h3>In the game now</h3>' + shots(LA_SHOTS)
    b += ('<figure class="wg-concept"><img src="art/los-angeles-ahead.svg" alt="Concept art of Los Angeles ahead: roads cut into the '
          'hills in switchbacks with houses on terraces and stilts, downtown towers with one going up under a crane, the freeway '
          'and an elevated Metro line, and new zones being painted on the flats" width="1000" height="600"><figcaption>'
          '<span class="tagline">Concept art</span>Where it\'s going: roads and zones painted on the city, and building on the '
          'hills: switchbacks held to a real grade, retaining walls, houses on terraces and on stilts, a viaduct over a canyon. '
          'The zone card is a mock-up of a tool that isn\'t built yet. An illustration of the plan, not a screenshot.</figcaption></figure>')
    b += ('<p><strong>Where it\'s going.</strong> Next, the tools Hill Valley already has: new streets and freeways, and zoning. '
          'Then building on the hills, which is why Los Angeles was chosen (the owner, 8 December: "What about elevation? I\'m '
          'thinking Los Angeles. Hollywood Hills."). Later, people in the buildings rather than estimates of them. And the owner\'s '
          'open questions for the county, to be decided later: a bridge to Catalina, and tunnels to the Antelope Valley.</p></section>')
    # The road.
    b += '<section class="section" id="the-road"><p class="eyebrow">Our drivable path</p><h2>The road ahead</h2>'
    b += ('<p>From the first house to the city, as a road. The paved stretch is built and playable; the two towns further on '
          'were built ahead as prototypes; the rest is the plan, which the <a href="roadmap.html">roadmap</a> and the '
          '<a href="decisions.html">decisions</a> follow in detail.</p>')
    b += road() + '</section>'
    return b


def main():
    out = page("Settlement — Where we're going",
               "Where Settlement is heading: Hill Valley in 1955 and Los Angeles today, built ahead as prototypes, with a "
               "three-minute highlight of driving around both, screenshots from the game, concept art and the road ahead.",
               body())
    open(f'{ROOT}/where-were-going.html', 'w').write(out)
    css = open(f'{ROOT}/style.css').read()
    if '\n/* where-were-going.html' in css:  # this page's block is the last in the file: write it again
        css = css[:css.index('\n/* where-were-going.html')]
    open(f'{ROOT}/style.css', 'w').write(css.rstrip('\n') + '\n' + CSS)
    # The home page: a card under the latest build, and a tile in Find your way.
    idx = open(f'{ROOT}/index.html').read()
    if 'where-were-going.html' not in idx:
        card = ('<p class="eyebrow">Where we\'re going</p><a class="wg-card" href="where-were-going.html">'
                '<img src="video/highlights-poster.jpg" alt="A frame from the highlight video: driving in the game" width="1280" height="720" loading="lazy">'
                '<span><strong>A town in 1955, and Los Angeles today</strong><span>Two scenarios built ahead of the game, where the '
                'settlement is heading: a three-minute highlight of driving around both, screenshots, concept art and the road '
                'ahead.</span><span class="cta-text">See where we\'re going →</span></span></a>')
        idx = idx.replace('<h3>Find your way</h3>', card + '<h3>Find your way</h3>', 1)
        tile = ('<a class="find-tile" href="where-were-going.html"><strong>Where we\'re going</strong><span>Hill Valley in 1955 '
                'and Los Angeles today: the video, screenshots, concept art and the road ahead.</span></a>')
        idx = idx.replace('<a class="find-tile" href="roadmap-forward.html#thinking-forward">', tile + '<a class="find-tile" href="roadmap-forward.html#thinking-forward">', 1)
        open(f'{ROOT}/index.html', 'w').write(idx)
    # The roadmap: a line pointing at it.
    rm = open(f'{ROOT}/roadmap.html').read()
    if 'where-were-going.html' not in rm:
        line = ('<p class="lead">Where all this is heading, with the two scenarios built ahead of the game: '
                '<a href="where-were-going.html">Where we\'re going</a>.</p>')
        rm = rm.replace('<h2>Build the game as we build the community.</h2>', '<h2>Build the game as we build the community.</h2>' + line, 1)
        open(f'{ROOT}/roadmap.html', 'w').write(rm)
    print('wrote where-were-going.html')


if __name__ == '__main__':
    main()
