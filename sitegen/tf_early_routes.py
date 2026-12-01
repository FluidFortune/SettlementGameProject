"""Thinking Forward, the Early Routes Amendment (owner, 1 Dec 2026): sections 67A (El Camino Viejo) and 67B (the
Stockton–Los Angeles Road), set into Part IV after section 67, with their sources (E1–E10) on the Sources page.
Text is the document's own. Its two original Settlement diagrams are rendered from the PDF; its tables are rebuilt as
HTML. Two historic maps it names in its sources but couldn't embed (the 1853 Tejon Pass map, the 1857 Britton & Rey
map) are shown from their Wikimedia Commons records, credited (the owner's standing call on named images).
Run after thinking_forward.py (which calls it); idempotent.
"""
import html, os, re, shutil
import pymupdf as fitz

ROOT = '/home/claude/projectsettlement'
D = f'{ROOT}/design'
IMG = f'{D}/img/tf'
PDF = '/mnt/user-data/uploads/a27cacb2-settlement_early_routes_el_camino_viejo_stockton_los_angeles.pdf'
MARK = '<!-- early-routes-amendment -->'

doc = fitz.open(PDF)
for pno, clip, name in [(1, fitz.Rect(45, 140, 567, 690), 'early-routes-map'), (4, fitz.Rect(48, 345, 564, 424), 'early-routes-layers')]:
    pix = doc[pno].get_pixmap(dpi=170, clip=clip)
    pix.save(f'{IMG}/{name}.png')
# The Commons maps (fetched once into /tmp/erimg; kept in the site).
for src, dst in [('/tmp/erimg/img1.jpg', 'commons-tejon-pass-1853.jpg'), ('/tmp/erimg/britton.jpg', 'commons-britton-rey-1857.jpg'),
                 ('/tmp/erimg/bdetail.jpg', 'commons-britton-rey-1857-detail.jpg')]:
    if os.path.exists(src):
        shutil.copy(src, f'{IMG}/{dst}')


def size(p):
    from PIL import Image
    with Image.open(p) as im:
        return im.size


def ref(t):
    t = html.escape(t, quote=False)
    t = re.sub(r'\[(E\d+)(?:[–-](E\d+))?\]', lambda m: '[' + '–'.join(f'<a class="dref" href="thinking-forward-5.html#ref-{x.lower()}">{x}</a>' for x in m.groups() if x) + ']', t)
    t = re.sub(r'\[(E\d+), (E\d+)(?:, (E\d+))?\]', lambda m: '[' + ', '.join(f'<a class="dref" href="thinking-forward-5.html#ref-{x.lower()}">{x}</a>' for x in m.groups() if x) + ']', t)
    return t


def P(t):
    return f'<p>{ref(t)}</p>'


def H4(t):
    return f'<h4>{html.escape(t)}</h4>'


def table(head, rows):
    th = ''.join(f'<th><strong>{html.escape(h)}</strong></th>' for h in head)
    tr = ''.join('<tr>' + ''.join(f'<td>{html.escape(c)}</td>' for c in r) + '</tr>' for r in rows)
    return f'<div class="table-wrap"><table><thead><tr>{th}</tr></thead><tbody>{tr}</tbody></table></div>'


def fig_own(name, alt, cap):
    w, h = size(f'{IMG}/{name}.png')
    return (f'<figure class="dfig"><a href="img/tf/{name}.png"><img src="img/tf/{name}.png" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"></a>'
            f'<figcaption>{ref(cap)} <small>Original Settlement graphic from the document.</small></figcaption></figure>')


def fig_commons(name, alt, credit, note):
    w, h = size(f'{IMG}/{name}')
    return (f'<figure class="dfig" id="photo-{name[:-4]}"><a href="img/tf/{name}"><img src="img/tf/{name}" alt="{html.escape(alt)}" width="{w}" height="{h}" loading="lazy"></a>'
            f'<figcaption>{credit} <small>{note}</small></figcaption></figure>')


TEJON = fig_commons('commons-tejon-pass-1853.jpg', 'Map and profile of the Tejon Pass, 1853',
    'Map and profile of the Tejon Pass, from explorations and surveys made under the direction of the Hon. Jefferson Davis, Secretary of War; Lt. R. S. Williamson, Lt. J. G. Parke and Isaac Williams Smith, 1853. Library of Congress, via <a href="https://commons.wikimedia.org/wiki/File:Map_and_profile_of_the_Tejon_Pass_-_from_explorations_and_surveys_LOC_98688419.jpg">Wikimedia Commons</a>. Public domain.',
    'Named in the document\'s sources [E10] but not embedded in it; shown here from the Commons record.')
BRITTON = fig_commons('commons-britton-rey-1857.jpg', 'Britton & Rey\'s Map of the State of California, 1857',
    'George H. Goddard, Britton &amp; Rey\'s Map of the State of California (San Francisco, 1857). David Rumsey Map Collection, via <a href="https://commons.wikimedia.org/wiki/File:Britton_%26_Rey%27s_Map_Of_The_State_Of_California._Compiled_from_the_U.S._Land_%26_Coast_Surveys,_the_several_Military_(IA_dr_britton-reys-map-of-the-state-of-california-compiled-from-the-us-land-00014036).jpg">Wikimedia Commons</a>. Public domain.',
    'The document\'s cartographic research lead [E9]; its download failed, so it is shown here from the Commons record.')
BRITTON_D = fig_commons('commons-britton-rey-1857-detail.jpg', 'Detail of the 1857 Britton & Rey map: the Tulare Valley, Tejon and Los Angeles',
    'Detail of the same map: the southern San Joaquin (Tulare) Valley, the Tejon country and Los Angeles County.',
    'A crop of the Commons image above; nothing else changed.')

A = ['<h3 id="s67a">67A. El Camino Viejo: the missing generation</h3>',
     '<p class="why">Founder’s observation: “I just remembered something about the Butterfield route. It somewhat coincided with an even earlier route. El Camino Viejo.”</p>',
     P('El Camino Viejo a Los Ángeles adds another generation to our transportation history, predating the Butterfield Overland Mail by several decades. This is particularly significant for Settlement because we are no longer just discussing successive generations of engineered highways. We are looking at the evolution of regional transportation from informal trails into organized commercial routes and eventually modern highway networks.'),
     P('The Butterfield route did not have to solve every geographical problem from scratch. Earlier travelers had already identified usable mountain passes, water sources and routes through California’s interior. These routes also drew on a landscape already traversed by Indigenous peoples; their colonial-era names should not be mistaken for the beginning of travel or trade in the region.'),
     H4('The shared southern alignment'),
     P('Both routes utilized the general corridor through the San Fernando Valley, Newhall Pass, the Santa Clarita Valley, San Francisquito Canyon, Elizabeth Lake and the vicinity of present-day Gorman. These are broad geographical relationships, not a claim that every historic trail and stage road followed exactly the same surveyed centerline. [E1, E2, E3]'),
     P('Farther north, the routes diverged. El Camino Viejo continued west through Cuddy Canyon and Cuddy Valley into the San Emigdio Mountains before descending into the San Joaquin Valley. The later Stockton–Los Angeles wagon road and Butterfield service used the more direct Grapevine Canyon passage, associated with Fort Tejon. The Ridge Route Communities Museum describes the older San Emigdio route losing importance during the 1850s as travel shifted to Grapevine Canyon. [E2, E3]'),
     TEJON,
     H4('The divergence in the Central Valley'),
     P('El Camino Viejo generally followed the western side of the San Joaquin Valley, connecting watering places and following the foothills of the Coast Ranges. Butterfield instead followed an inland route serving communities on the eastern side of the valley, including the Porterville and Visalia areas. Interestingly, modern Interstate 5 returns to something more closely resembling the western-valley routing philosophy of El Camino Viejo, although for substantially different engineering and economic reasons. The comparison is one of broad corridor choice, not exact alignment or direct descent. [E1–E5]'),
     H4('One problem, several inland routes'),
     P('The routes share a southern approach, then separate according to the mountain crossing, destinations and travel requirements of their era. The map deliberately separates overlapping lines so that each corridor remains identifiable.'),
     fig_own('early-routes-map', 'Schematic map: El Camino Viejo, the Stockton–Los Angeles Road, the Butterfield Overland Mail and modern I-5 between Los Angeles and Stockton',
             'Original Settlement vector illustration, based on sources E1–E7. Schematic, not to scale; not intended for navigation or precise historical alignment. The Butterfield line reached San Francisco rather than Stockton.'),
     H4('The expanded transportation genealogy'),
     table(['Era', 'Route or network', 'Primary transportation function'], [
         ['Precolonial', 'Indigenous trail networks', 'Travel, trade and communication'],
         ['Spanish colonial era', 'El Camino Real', 'Missions and coastal settlements'],
         ['Late 18th–early 19th century', 'El Camino Viejo', 'Interior travel, livestock and commerce'],
         ['1850s', 'Stockton–Los Angeles Road', 'Wagon transportation and regional commerce'],
         ['1858–1861', 'Butterfield Overland Mail', 'Organized passenger and mail service'],
         ['1870s onward', 'Southern Pacific via Tehachapi', 'Regional railway transportation'],
         ['1915', 'Original Ridge Route', 'Direct automobile transportation'],
         ['1933', 'Ridge Route Alternate', 'Improved automobile and freight transportation'],
         ['1940s–1950s', 'Divided US 99', 'Increased highway capacity'],
         ['1960s–1970s', 'Interstate 5', 'Modern controlled-access transportation']]),
     H4('Why this is especially important for Settlement'),
     P('El Camino Viejo is actually contemporary with the founding of our settlement in 1824. It provides a historical model for what a regional transportation network could look like during the game’s earliest decades. The original wagon road need not be the beginning of transportation history in our valley. There may already be established Indigenous trails, seasonal travel routes, mountain crossings and informal trading paths. The Hales might discover and improve an existing route rather than establish an entirely new one.'),
     P('Over subsequent generations, that inherited route might be improved for wagon transportation, incorporated into a regional mail route, partially bypassed by a railway, paved for early automobiles, superseded by an engineered highway, or preserved as a historical trail.'),
     P('Transportation history is not necessarily a straight line of successive improvements. It is a branching genealogy of routes. A modern engineer might select a corridor abandoned a century earlier because technological advances have made its original disadvantages irrelevant. An old trail and a modern freeway might occupy similar geographical corridors despite several intervening generations taking entirely different routes.')]

B = ['<h3 id="s67b">67B. The Stockton–Los Angeles Road</h3>',
     '<p class="why">Founder’s amendment: “And the Stockton-Los Angeles route too.”</p>',
     P('The Stockton–Los Angeles Road merits its own section, rather than merely an entry in the chronology. The road emerged in the early 1850s as gold discoveries, freight demand and settlement on the eastern side of the San Joaquin Valley created a new reason to travel through the interior. The California Office of Historic Preservation explicitly identifies the later Butterfield route as following an earlier emigrant trail developed in the 1850s as part of this road. Fountain Springs, at a junction with a road to the Kern River gold mines, was established before 1855 and subsequently became a Butterfield station. [E4, E5]'),
     P('The road thus represents a distinct phase between El Camino Viejo and the transcontinental stage service. It was a regional wagon and freight corridor before a national mail operator made use of it. Its eastern-valley alignment connected communities and mining districts rather than simply minimizing the distance between Los Angeles and the Bay Area.'),
     H4('A contemporary document, not just a later reconstruction'),
     P('A California legislative resolution certified on April 4, 1857, and printed by the United States Senate on December 9, 1857, requests weekly overland mail service from Stockton to San Diego through Millerton, Visalia, Woodville, the Sebastian Indian Reservation, Fort Tejon, Los Angeles, San Juan Capistrano and San Luis Rey. [E6] This is strong contemporary evidence of the intended regional service relationship before Butterfield began operation. It is not an engineering survey and does not establish the exact alignment of every segment or prove that the requested service was implemented.'),
     P('The resolution is especially useful because Stockton and San Francisco were not interchangeable destinations. The later Butterfield service linked San Francisco to the eastern United States; its route used portions of the Stockton–Los Angeles Road but did not simply run to Stockton and back out again. Caltrans’ historical context for townsites also recognizes this partial reuse. [E7, E8]'),
     H4('The surviving evidence'),
     P('Historic road names, old stage-route segments, river crossings and local landmarks can preserve portions of a nineteenth-century network without retaining the whole road. California Historical Landmark 471 commemorates the Butterfield stage route near Lindsay; Landmark 648 commemorates Fountain Springs. The latter illustrates how a junction may first be valuable to mining traffic and later become important to an entirely different commercial service. [E4, E5]'),
     P('The 1857 Britton & Rey map offers a contemporary cartographic research lead. It should be compared with later maps and property records before identifying specific surviving pavement or individual modern street alignments. [E9]'),
     BRITTON, BRITTON_D,
     H4('The road is not the service'),
     P('This distinction is fundamental to Settlement. A road may exist because agricultural households, traders or mining enterprises need to move goods. A mail contractor may subsequently establish a scheduled service along only part of that same road. The contractor has different objectives from the people who initially created or maintained the route.'),
     table(['Layer', 'What it represents', 'Possible change'], [
         ['Physical corridor', 'An actual trail or wagon road', 'Grading, maintenance, realignment'],
         ['Regional trade network', 'Connections between markets and suppliers', 'New destinations, changing demand'],
         ['Scheduled service', 'Mail, passenger or freight operator', 'Route change, new stops, cancellation'],
         ['Supporting facilities', 'Ferries, wells, stables, inns and repair shops', 'Expansion, closure, reuse']]),
     H4('A branching transport network, not a linear upgrade'),
     fig_own('early-routes-layers', 'Diagram: inherited trail, wagon and freight road, mail service',
             'Original Settlement diagram. The service is layered onto the road; both retain independent identities. Physical reuse does not require identical endpoints, ownership or purpose.'),
     P('A wagon road built in the 1820s might attract local produce traffic, then become part of a regional freight corridor. Later a stage operator could choose it because the community offers water, fresh horses and secure accommodation. The operator might leave for a more reliable crossing elsewhere, while local freight continues using the road. A railway could subsequently make the long-distance service obsolete without eliminating the settlement or its original street network.'),
     P('The design implication is to record physical assets, transportation relationships and operating services independently. A single road segment may simultaneously serve multiple networks. A route cancellation should terminate the service or remove the link from that network, not automatically delete the underlying road. This also lets the historical journal distinguish a road’s construction date from the date of a named service that later used it.'),
     P('The historical progression is therefore not El Camino Viejo → Butterfield → Ridge Route alone. The Stockton–Los Angeles Road is an essential intervening commercial and engineering layer, and other routes coexist throughout the sequence.'),
     '<p class="dnote"><small>Sections 67A and 67B are the Early Routes Amendment (1 December 2026), set in after section 67. Its sources, E1 to E10, are on the <a href="thinking-forward-5.html#early-routes-sources">Sources page</a>. The document says its two diagrams are original schematic artwork, and that its downloads of the 1857 Senate document scan and the historic map failed; the 1857 map and the 1853 Tejon Pass map are shown above from their Commons records. The Senate document is not.</small></p>']

LEDGER = [('E1', 'Caminos SJV, Spanish California 1772–1821', 'Route itinerary and watering places.', ''),
          ('E2', 'Ridge Route Communities Museum and Historical Society, Historic Overview of Rancho San Emigdio', '', ''),
          ('E3', 'Gribblenation, Legend of the Ridge Route (2018)', 'Secondary reconstruction of mountain alignments.', ''),
          ('E4', 'California Office of Historic Preservation, Butterfield Stage Route, Landmark 471', '', ''),
          ('E5', 'California Office of Historic Preservation, Fountain Springs, Landmark 648', '', ''),
          ('E6', '35th Congress, 1st Session, Senate Misc. Doc. 2, Resolution of the Legislature of California, 1857', 'Primary document, inspected scan.', ''),
          ('E7', 'Caltrans, A Historical Context and Archaeological Research Design for Townsite Properties in California', '', ''),
          ('E8', 'National Park Service, Butterfield Overland National Historic Trail and stage stations', '', ''),
          ('E9', 'George H. Goddard, Britton & Rey’s Map of the State of California (1857), David Rumsey Map Collection', '', 'thinking-forward-4.html#photo-commons-britton-rey-1857'),
          ('E10', 'Map and profile of the Tejon Pass (1853), Rod Library Maps 615, University of Northern Iowa', '', 'thinking-forward-4.html#photo-commons-tejon-pass-1853')]


# The amendment's "Open source / archive record" links, read from the PDF's link annotations.
URLS = {'E1': 'https://caminossjv.org/1772-1821-spanish-california/', 'E2': 'https://ridgeroutemuseum.org/historic-overview-of-rancho-san-emigdio/', 'E3': 'https://www.gribblenation.org/2018/11/legend-of-ridge-route-history-of.html', 'E4': 'https://ohp.parks.ca.gov/ListedResources/Detail/471', 'E5': 'https://ohp.parks.ca.gov/ListedResources/Detail/648', 'E6': 'https://www.govinfo.gov/content/pkg/SERIALSET-00934_00_00-003-0002-0000/pdf/SERIALSET-00934_00_00-003-0002-0000.pdf', 'E7': 'https://dot.ca.gov/-/media/dot-media/programs/environmental-analysis/documents/ser/townsites-a11y.pdf#page=44', 'E8': 'https://www.nps.gov/articles/000/butterfield-overland-trail-stage-stations.htm', 'E9': 'https://www.davidrumsey.com/maps6093.html', 'E10': 'https://scholarworks.uni.edu/rodmaps/615/'}


def ledger():
    lis = ''
    for rid, title, desc, shown in LEDGER:
        extra = f'<br><a href="{html.escape(URLS[rid])}">{html.escape(URLS[rid])}</a>'
        extra += f'<br><em>Now shown with the text: <a href="{shown}">view it there</a>.</em>' if shown else ''
        lis += f'<li id="ref-{rid.lower()}"><strong>[{rid}] {html.escape(title)}</strong> <span>{html.escape(desc)}</span>{extra}</li>'
    return (f'{MARK}<h3 id="early-routes-sources">Early Routes Amendment: sources (sections 67A–67B)</h3>'
            f'<ul class="dledger">{lis}</ul>'
            '<p class="dnote"><small>Visual provenance, from the amendment: both new diagrams are original schematic vector artwork prepared for Settlement, not archival maps. The 1857 Senate document scan was inspected, but downloading the source bytes failed; the historic map download also returned an access error. On this site the 1857 Britton &amp; Rey map and the 1853 Tejon Pass map are shown from their Wikimedia Commons records (public domain).</small></p>')


# ---- Part IV: insert after section 67, before 68
p4 = f'{D}/thinking-forward-4.html'
s = open(p4).read()
if MARK not in s:
    i = s.index('<h3 id="s68">')
    s = s[:i] + MARK + '\n'.join(A + B) + '\n' + s[i:]
    s = s.replace('<a href="#s67">67. Historical geography beneath the modern landscape</a>',
                  '<a href="#s67">67. Historical geography beneath the modern landscape</a> · <a href="#s67a">67A. El Camino Viejo: the missing generation</a> · <a href="#s67b">67B. The Stockton–Los Angeles Road</a>', 1)
    # Where the game stands, against the amendment.
    s = s.replace('<li><span class="badge next">Open</span> Early transport decisions',
                  '<li><span class="badge next">Open</span> An inherited route (§67A): the valley trail is cut new in 1826 (step 25). The Hales could instead find and improve a track already there, a seasonal path or an older trading route. Open in the decision tree.</li>'
                  '<li><span class="badge next">Gap</span> The road is not the service (§67B): today the trail record holds its line, its traffic and its trade together. Jonas Reed\'s post (step 36) is the first supporting facility on it, kept as its own record. A scheduled service would need its own record too.</li>'
                  '<li><span class="badge next">Open</span> Early transport decisions', 1)
    open(p4, 'w').write(s)
# ---- Sources
p5 = f'{D}/thinking-forward-5.html'
s = open(p5).read()
if MARK not in s:
    i = s.index('<aside class="dstands"')
    s = s[:i] + ledger() + s[i:]
    s = s.replace('<p class="dsections">', '<p class="dsections"><a href="#early-routes-sources">Early Routes Amendment: sources</a> · ', 1)
    open(p5, 'w').write(s)
# ---- Overview contents
p0 = f'{D}/thinking-forward.html'
s = open(p0).read()
if MARK not in s:
    s = s.replace('<a href="thinking-forward-4.html#s67">67. Historical geography beneath the modern landscape</a>',
                  '<a href="thinking-forward-4.html#s67">67. Historical geography beneath the modern landscape</a> · <a href="thinking-forward-4.html#s67a">67A. El Camino Viejo: the missing generation</a> · <a href="thinking-forward-4.html#s67b">67B. The Stockton–Los Angeles Road</a>', 1)
    s = s.replace('<h3>Contents</h3>', MARK + '<p class="dnote"><small>1 December 2026: the Early Routes Amendment adds sections 67A (El Camino Viejo) and 67B (the Stockton–Los Angeles Road) to Part IV, with sources E1–E10.</small></p><h3>Contents</h3>', 1)
    open(p0, 'w').write(s)
print('early routes amendment in')
