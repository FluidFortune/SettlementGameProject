# Roadmap — living copy

The design site (`website/`, section 06) has the original roadmap. This file tracks where the game actually is against it,
what we've added, and gaps found when checking it. Check here before each build; update after. Milestones are flexible —
"add mechanics when the community needs them" — so the point is to not miss things, not to follow the list blindly.

## Original milestones and status (as of 2026-11-28)

| Version | Original objective | Status |
|---|---|---|
| 0.0.1 | Terrain, creek, first house, persistent world | **Done**, except terrain is flat (see gaps) |
| 0.0.2 | Survival and resource management | **Done**: individual needs, health, death; priorities; spoilage; storage |
| 0.0.3 | Second household and exchange | Not started |
| 0.0.4 | Paths, movement, land ownership | Paths **done** early; land ownership not started |
| 0.0.5 | Agriculture and occupations | Garden **done** early (crops, seasons, frost); fields, livestock, occupations not started |
| 0.1.0 | Functioning settlement | — |
| 0.2.0 | Commerce and communal buildings | — |
| 0.3.0 | Village and organized infrastructure | — |
| 0.4.0 | Population and governance | — |
| 0.5.0 | Technology and industry | — |
| 0.6.0 | Regional settlements and trade | Groundwork: regional coordinates and zones in records (done) |
| 0.7.0 | Advanced transport and utilities | — |
| 0.8.0 | Modern urban, suburban and rural development | — |
| 0.9.0 | Social simulation and street-level exploration | — |
| 1.0.0 | Mature settlement evolution simulation | — |

Note: our build notes called the garden work "0.0.2". By the original numbering, garden/farming belongs to 0.0.5. Going
forward, versions follow the original table above.

### Built that the roadmap didn't list
Weather and climate (only implied by "Environment: resources/weather" in the architecture); food spoilage and the root cellar;
rain barrel; construction by the household with real timber; skills; life histories; US/metric units.

## Gaps found when checking the roadmap

**Ahead of their place in the roadmap (needed sooner than listed):**
- **Real terrain (elevation).** 0.0.1 promised "basic 3D terrain"; the valley is flat. Floods, high ground, drainage,
  irrigation by gravity, wells (water table), and where to put a house all depend on it. *Next.*
- **A living creek.** Flow should rise with rain and spring snowmelt, fall in dry summers, flood its banks, and freeze in hard
  winters. The Hales live ~11 m from it. Floods don't wait until 1905. *Next, with terrain.*
- **Irrigation and rudimentary flood control.** Ditches from the creek to gardens and fields; raised ground, banks and
  drainage. Comes with fields and the second household — earlier than "organized infrastructure" (0.3.0).
- **Water as a network with visible strain** — well before aqueducts. See design notes (Considering).
- **Sanitation and waste.** The roadmap only has "sanitation" in the electrification era; privies, contamination and disease
  matter from the second household on.

**Not on the roadmap at all:**
- Region and climate choice as scenarios (owner's idea; LA basin example).
- Watersheds, water rights and agreements between settlements; flood plains; drought.
- Fire: wooden buildings, chimney fires, wildfire. A classic early-settlement disaster and an early reason for cooperation.
- Livestock (a cow, chickens, oxen or a horse) — central to an 1820s farm, and the start of animal transport.
- Where people come from: births, children growing up and marrying, settlers arriving. The second household has to come from somewhere.
- Stone as a resource (on the 0.0.1 checklist: "timber, stone, food and water"); only timber is used so far.
- Save history / "time machine" (versioned snapshots, not just a versioned file format).
- Memory and performance budget as the playing field grows.
- Display settings: units (done), touch controls for tablets (deferred).

**Possible conflict to resolve:** the site says settlements in a region "grow at different rates" (SimCity 4). With one shared
clock (decided for now), they still can — growth rate isn't time — but no settlement's calendar runs ahead of another's.

## Hardware note
The site lists a Fedora laptop and an M1 Mac Mini. The owner currently plays on a MacBook Air (lid closed, external display,
Logitech MX Master 3S). Treat the MacBook Air as the baseline machine for performance and memory.
