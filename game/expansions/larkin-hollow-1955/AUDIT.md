# Code audit, 8 December 2026

Asked for by the owner ("Full code audit and add those things in"). Read as: every line of the Hill Valley Scenario's
scripts, and a health check of the 1827 game (tests, a long run, the project's own rules, the editor's warnings), not a
line-by-line review of the 1827 game's 25,000 lines.

## How it was done
- Read through every scenario script.
- Ran the project with every editor warning turned into an error (in a throwaway copy), to list what the editor shows.
- Checked what's on the screen at the real window size, and looked at fresh renders.
- Made a town with the 5 Dec build (freeway half built, two zones) and kept it as a fixture, so the new build is checked
  against opening an old save.

## Found in the scenario: all fixed, each with a check where one can be made

Things the player saw (or couldn't):
1. **The key list was drawn off the top of the screen**, from the first build. Its place was set after it was added to
   the screen, which Godot reads as a distance from the top, so it sat 250 px above it. This is very likely why driving
   and building had to be asked about. The screen is now laid out by containers anchored to its edges, and a check
   fails if any readout or button is off it.
2. **Roads and decks were lit from underneath**, so every road was near-black. Their corners were listed in the order
   the renderer takes for a back face. The shape-drawing helper now orders every triangle by the way it faces.
3. **Sidewalks and centre lines stopped in the wrong places**: 1,296 m from the crossing on Main Street, so they ran
   straight across junctions. (The wrong coordinate was used for where a road starts.)
4. **The woods reshuffled whenever anything was cleared**: trees shared one run of random numbers, so dropping one
   moved all that came after. A tree's place and shape now depend only on itself.
5. **Street trees stood in cross streets**, and were left standing in a cleared freeway path. Trees on ground only
   planned for a road went early; trees on a zone's lots never went. Now: cleared ground loses its trees when it's
   cleared, a lot when it's graded.
6. Parked cars at the square stood on the sidewalks.
7. With the build bar open, **Enter started the Kettle**; closing the bar in the middle of a plan **left the tool live**,
   so clicks went on placing points. Space un-paused to the slowest speed whatever speed you'd been at.
8. Work within a stage was drawn only when something else changed, so building went in jumps. What's under way is now
   drawn again every second while crews are at it.
9. Freeway sections filled with cars before any ramp existed, cars never used a ramp, and ramps were built last.
   Now one network, pruned of dead ends, and work goes from the first end along the route.
10. **A zone's streets ran through houses without taking them down**, and the plan didn't say. Plans counted unbuilt lots
    as houses; a building in the way of two plans could be left standing in the first one's path.
11. Every street in a zone got the same name.

The safety of the save:
12. **A save the build couldn't read was replaced by a new town** at the next autosave. Now it's set aside under
    another name and the screen says so.
13. The save was written in place, so a crash part-way could leave half a file. Now written beside it and swapped in.
14. After loading, ground under approved works wasn't marked as taken, so a new zone could put lots under a freeway.
15. The Kettle's height wasn't saved.

Speed, and the same game on every machine:
16. Records were found by searching every road, piece of work and building (about a dozen searches of 1,100 records a
    frame, more at speed). Now looked up by id. The readout's figures are counted three times a second, not every frame.
17. The real clock decided when builders looked for work inside game time, so a slow machine played a different game.
    It goes by game time now.
18. Streets and trees were rebuilt from inside the game's clock; now at most once a frame, from the frame.

Tidying:
19. Dead code (a call that did nothing, a line that could never run, unused constants), a slip that used x for z (harmless,
    the map is square), the centre zone found by position in a list rather than by name. All 12 editor warnings in the
    scenario are gone. Traffic and the monorail are files of their own; `larkin.gd` is still 2,200 lines and its drawing
    could move out next.

## Left as it is, and worth knowing
- The town's neighbourhoods have a few dead-end streets where one block stops 24 m short of the next. Cars turn round.
- Cars don't give way to each other or to the Kettle.
- A change in behaviour for an existing town: a zone must now be joined to the town's roads. A zone laid out on its own
  under the 5 Dec build stops building until a road reaches it, and the readout says so.

## The 1827 game: health check
- **Tests:** all 1,015 pass, before this build and after it.
- **Long run:** one year from the owner's save of 11 Dec 1826, seed 3, saving and loading on the way: "no problems".
- **The project's rules:** the simulation core names no scene or screen class; the scene and side panel hear `changed`
  through a flag (`paths_changed` goes straight to a redraw, which is fine: it's rare); no save file or editor cache is
  committed; no TODO or FIXME is left in the code.
- **Editor warnings:** 171 across the game, none a fault on inspection. 56 are whole-number divisions, every one
  calendar or grid arithmetic that means to drop the remainder; 24 unused local variables; 19 static functions called
  through an instance; about 45 names that shadow another; 12 same-name declarations; 7 unused parameters (handlers
  that share a signature). Left alone: changing tested code for style isn't worth the risk without a reason.
- **Not done:** reading the 1827 game line by line.
