## Grass on the land (step 49). The owner, 3 Dec: "my concern about the 'hay mowing' here is that they might be
## hay-ing at a pace faster than what the grass grows/re-grows at. Are we re-growing grass every year?" Until now a
## stint of haying brought 150 kg wherever it was, however much had been cut: in his 1826 game the Hales had 14 t up
## by 15 September, about 14 acres of mown grass at the 1820s' ton an acre.
##
## The ground is cut into cells (8 m). Each grows a summer's grass, counted as the hay it makes: the creek flats the
## most (about a ton an acre), the hillsides less, little among the trees, none under a building, a garden or a
## meadow (a sown meadow is counted on its own, step 48). It comes up from April and stands full from July.
## Haying takes the standing grass nearest home first, on the family's own land or land nobody holds, and walks
## farther as the near ground is cut. A stint mows so much ground (about 600 square metres in six hours), so on thin
## grass it brings less for the work. Ground cut by mid-summer grows a light second crop (rowen) by September. The
## next summer it's all back.
##
## The cattle graze the same grass from spring to the fall, the nearest to the house first, as much a day as they'd
## eat in hay. When the near ground is eaten down they range the woods, as frontier cattle did, and the mowers walk
## farther: a cow needs her pasture as well as her winter's hay.
##
## The simulation keeps what's been cut this year (saved); what each cell grows and who may cut it is worked out
## from the trees, the buildings and the claims (not saved).
extends RefCounted

const Settlers = preload("res://scripts/simulation/settlers.gd")


static func G(sim) -> Dictionary:
	return sim.animal_rules.get("grass", {})


static func cell_m(sim) -> float:
	return float(G(sim).get("cell_m", 8.0))


static func cells_across(sim) -> int:
	return maxi(int(sim.zone_size() / cell_m(sim)), 1)


## The cell at a point (region coordinates, the active zone), or -1 outside it.
static func cell_at(sim, x: float, z: float) -> int:
	var o: Vector3 = sim.zone_origin()
	var c := cell_m(sim)
	var n := cells_across(sim)
	var ix := floori((x - o.x) / c)
	var iz := floori((z - o.z) / c)
	if ix < 0 or iz < 0 or ix >= n or iz >= n:
		return -1
	return ix + iz * n


static func centre(sim, idx: int) -> Vector2:
	var o: Vector3 = sim.zone_origin()
	var c := cell_m(sim)
	var n := cells_across(sim)
	return Vector2(o.x + (float(idx % n) + 0.5) * c, o.z + (float(idx / n) + 0.5) * c)


# --- What the ground grows, and whose it is (worked out, not saved) ------------------------------------------

## The parties that cut grass: the household's id, or a neighbour's.
static func _key(sim) -> String:
	# Numbers, not text: worked out once a simulated hour, so it has to be cheap.
	var t := float(sim.claims.size()) * 1000003.0 + float(_building_count(sim)) * 1009.0 + _footprints(sim)
	var k := 1
	for c in sim.claims:
		k += 1
		t += float(str(c.get("holder", "")).hash() % 100003) * 0.37 * k + (31.0 if str(c.get("status", "")) == "abandoned" else 0.0) * k \
			+ (float(c.get("x", 0)) * 1.3 + float(c.get("z", 0)) * 1.7 + float(c.get("width", 0)) * 2.3 + float(c.get("depth", 0)) * 2.9) * k
	return "%s|%.3f" % [sim.active_zone, t]


## A number that changes when any building's footprint or place does (a family's garden dug bigger in the spring:
## a game loaded from a save saw the bigger garden, the game that saved it didn't).
static func _footprints(sim) -> float:
	var t := 0.0
	var all: Array = [sim.buildings]
	for n in sim.neighbors:
		all.append(n.get("buildings", []))
	for list in all:
		for b in list:
			var fp: Dictionary = b.get("footprint", {})
			var p: Dictionary = b.get("position", {})
			t += float(fp.get("width", 0)) * 7.0 + float(fp.get("depth", 0)) * 13.0 + float(p.get("x", 0)) * 0.1 + float(p.get("z", 0)) * 0.3 + float(b.get("rotation_y_degrees", 0.0)) * 0.01
	return t


static func _building_count(sim) -> int:
	var k: int = sim.buildings.size()
	for n in sim.neighbors:
		k += (n.get("buildings", []) as Array).size()
	return k


## The maps: per cell, the grass a summer grows (kg, as hay) and who holds the ground ("" for nobody). The land is
## looked at again once a simulated hour (a new claim, a building staked, trees felled).
static func maps(sim) -> Dictionary:
	var gc: Dictionary = sim.grass_cache
	var t: int = sim.clock.total_hours
	if gc.has("base") and int(gc.get("checked_at", -1)) == t:
		return gc
	gc["checked_at"] = t
	var key := _key(sim)
	if str(gc.get("key", "")) != key:
		_build(sim, gc)
		gc["key"] = key
		gc["lists"] = {}
	_fell_since(sim, gc)
	return gc


static func _build(sim, gc: Dictionary) -> void:
	var g := G(sim)
	var n := cells_across(sim)
	var c := cell_m(sim)
	var area := c * c
	var flat_kg := float(g.get("kg_per_m2", {}).get("flat", 0.25))
	var up_kg := float(g.get("kg_per_m2", {}).get("upland", 0.12))
	var flat_m := float(g.get("flat_within_m", 34.0))
	var half_channel := float(sim.terrain.channel_half_width) if sim.terrain != null else 1.75
	var base := PackedFloat32Array()
	base.resize(n * n)
	for idx in n * n:
		var p := centre(sim, idx)
		var d: float = sim.terrain.distance_to_creek(p.x, p.y) if sim.terrain != null else 100.0
		# The creek and a metre of bank grow none: a cell it runs through grows on what's left of it.
		var dry := clampf((d - (half_channel + 1.0)) / c + 0.5, 0.0, 1.0)
		base[idx] = area * dry * (flat_kg if d <= flat_m else up_kg)
	# Trees: each standing tree shades part of its cell.
	var trees := PackedInt32Array()
	trees.resize(n * n)
	var tree_cell := {}
	for t in sim.trees:
		var idx := cell_at(sim, float(t["x"]), float(t["z"]))
		tree_cell[int(t["i"])] = idx
		if idx >= 0 and not sim.is_felled(int(t["i"])):
			trees[idx] += 1
	# Buildings, gardens, meadows, anything staked: no wild grass under them.
	var blocked := {}
	var all: Array = sim.buildings.duplicate()
	for nb in sim.neighbors:
		all.append_array(nb.get("buildings", []))
	for b in all:
		_mark_footprint(sim, b, blocked)
	# Who holds each cell.
	var holder := PackedInt32Array()
	holder.resize(n * n)
	holder.fill(-1)
	var holders: Array = []
	for cl in sim.claims:
		if str(cl.get("status", "")) == "abandoned":
			continue  # a family that left: nobody's there to mind it
		var hid := str(cl.get("holder", ""))
		if hid == "":
			continue
		var hi := holders.find(hid)
		if hi < 0:
			holders.append(hid)
			hi = holders.size() - 1
		var r := 0.5 * Vector2(float(cl["width"]), float(cl["depth"])).length()
		var o: Vector3 = sim.zone_origin()
		var x0 := maxi(floori((float(cl["x"]) - r - o.x) / c), 0)
		var x1 := mini(floori((float(cl["x"]) + r - o.x) / c), n - 1)
		var z0 := maxi(floori((float(cl["z"]) - r - o.z) / c), 0)
		var z1 := mini(floori((float(cl["z"]) + r - o.z) / c), n - 1)
		for iz in range(z0, z1 + 1):
			for ix in range(x0, x1 + 1):
				var idx := ix + iz * n
				var p := centre(sim, idx)
				if sim.in_claim(cl, p.x, p.y):
					holder[idx] = hi
	gc["base"] = base
	gc["trees"] = trees
	gc["blocked"] = blocked
	gc["holder"] = holder
	gc["holders"] = holders
	gc["tree_cell"] = tree_cell
	gc["felled_seen"] = sim.felled_trees.size()


static func _mark_footprint(sim, b: Dictionary, blocked: Dictionary) -> void:
	var fp: Dictionary = b.get("footprint", {})
	var pos: Dictionary = b.get("position", {})
	if fp.is_empty() or pos.is_empty():
		return
	var w := float(fp.get("width", 0)) + 2.0
	var d := float(fp.get("depth", 0)) + 2.0
	var cx := float(pos.get("x", 0))
	var cz := float(pos.get("z", 0))
	var th := deg_to_rad(float(b.get("rotation_y_degrees", 0.0)))
	var c := cell_m(sim)
	var r := 0.5 * Vector2(w, d).length()
	var n := cells_across(sim)
	var o: Vector3 = sim.zone_origin()
	for iz in range(maxi(floori((cz - r - o.z) / c), 0), mini(floori((cz + r - o.z) / c), n - 1) + 1):
		for ix in range(maxi(floori((cx - r - o.x) / c), 0), mini(floori((cx + r - o.x) / c), n - 1) + 1):
			var idx := ix + iz * n
			var p := centre(sim, idx) - Vector2(cx, cz)
			var lx := p.x * cos(th) - p.y * sin(th)
			var lz := p.x * sin(th) + p.y * cos(th)
			if absf(lx) <= w / 2.0 + c * 0.35 and absf(lz) <= d / 2.0 + c * 0.35:
				blocked[idx] = true


## Trees felled since the maps were made open their cells a little.
static func _fell_since(sim, gc: Dictionary) -> void:
	var seen := int(gc.get("felled_seen", 0))
	var now: int = sim.felled_trees.size()
	if now == seen:
		return
	if now < seen:
		_build(sim, gc)  # a load: start again
		gc["lists"] = {}
		return
	var tree_cell: Dictionary = gc["tree_cell"]
	var trees: PackedInt32Array = gc["trees"]
	for k in range(seen, now):
		var idx := int(tree_cell.get(int(sim.felled_trees[k]), -1))
		if idx >= 0 and trees[idx] > 0:
			trees[idx] -= 1
	gc["trees"] = trees
	gc["felled_seen"] = now


## What a cell grows in a full summer (kg, as hay).
static func full_kg(sim, idx: int) -> float:
	return _full(_ctx(sim), idx)


## Everything a run of cell look-ups needs, fetched once.
static func _ctx(sim) -> Dictionary:
	var gc := maps(sim)
	var g := G(sim)
	return {"base": gc["base"], "trees": gc["trees"], "blocked": gc["blocked"], "holder": gc["holder"], "holders": gc["holders"],
		"shade": float(g.get("per_tree_shade", 0.35)), "growth": growth(sim), "cut": _year(sim)["cut"], "grazed": _year(sim).get("grazed", {}),
		"today": Settlers.today_no(sim) - Settlers._day_no(sim.clock.year, 1, 1) + 1,
		"rowen": float(g.get("rowen_share", 0.3)), "rowen_after": float(g.get("rowen_after_days", 30)), "rowen_days": float(g.get("rowen_days", 40))}


static func _full(cx: Dictionary, idx: int) -> float:
	if idx < 0 or (cx["blocked"] as Dictionary).has(idx):
		return 0.0
	return float((cx["base"] as PackedFloat32Array)[idx]) * maxf(1.0 - float(cx["shade"]) * float((cx["trees"] as PackedInt32Array)[idx]), 0.0)


static func _standing(cx: Dictionary, idx: int) -> float:
	var full := _full(cx, idx)
	if full <= 0.0:
		return 0.0
	var eaten := float((cx["grazed"] as Dictionary).get(str(idx), 0)) / 100.0
	var cut: Array = (cx["cut"] as Dictionary).get(str(idx), [])
	if cut.is_empty():
		return maxf(full * float(cx["growth"]) - eaten, 0.0)
	# Rowen: ground cut early grows a light second crop.
	var since := float(int(cx["today"]) - int(cut[1]))
	var re := float(cx["rowen"]) * clampf((since - float(cx["rowen_after"])) / float(cx["rowen_days"]), 0.0, 1.0)
	return maxf(full * float(cx["growth"]) * (1.0 + re) - float(cut[0]) / 100.0 - eaten, 0.0)


## Who holds a cell: a household id, or "".
static func holder_of(sim, idx: int) -> String:
	var gc := maps(sim)
	var h := int((gc["holder"] as PackedInt32Array)[idx]) if idx >= 0 else -1
	return str((gc["holders"] as Array)[h]) if h >= 0 else ""


# --- The season -----------------------------------------------------------------------------------------

## How much of a summer's grass stands by today (0 in winter, rising from April, full from July).
static func growth(sim) -> float:
	var pts: Array = G(sim).get("growth", [[4, 1, 0.0], [5, 15, 0.45], [6, 15, 0.9], [7, 10, 1.0], [10, 31, 1.0]])
	var today: int = Settlers._day_no(sim.clock.year, sim.clock.month, sim.clock.day)
	var prev_no := -1
	var prev_f := 0.0
	for p in pts:
		var no: int = Settlers._day_no(sim.clock.year, int(p[0]), int(p[1]))
		if today <= no:
			if prev_no < 0:
				return 0.0
			return lerpf(prev_f, float(p[2]), float(today - prev_no) / maxf(float(no - prev_no), 1.0))
		prev_no = no
		prev_f = float(p[2])
	return 0.0  # past the last point: the grass is done for the year


## This year's cutting and grazing: {"year", "cut": {idx: [hundredths of a kg cut, day of the year it was first
## cut]}, "grazed": {idx: hundredths of a kg}, "made": {party: kg}}. Whole numbers, so the save stays small (with ten
## families' cattle there are thousands of cells by the fall). Read as empty in a new year; started again the first
## time anything is cut or grazed in it (so looking doesn't change the game).
static func _year(sim) -> Dictionary:
	var gr: Dictionary = sim.grass
	if int(gr.get("year", 0)) != int(sim.clock.year):
		return {"year": sim.clock.year, "cut": {}, "made": {}, "grazed": {}}
	return gr


static func _year_to_write(sim) -> Dictionary:
	var gr: Dictionary = sim.grass
	if int(gr.get("year", 0)) != int(sim.clock.year):
		gr["year"] = sim.clock.year
		gr["cut"] = {}
		gr["made"] = {}
		gr["grazed"] = {}
	return gr


## Hay a party has made from the wild grass this year (kg).
static func made(sim, party: String) -> float:
	var gr := _year(sim)
	return float((gr.get("made", {}) as Dictionary).get(party, 0.0))


## Standing grass in a cell today (kg, as hay).
static func standing(sim, idx: int) -> float:
	return _standing(_ctx(sim), idx)


# --- Where to mow, and mowing ----------------------------------------------------------------------------

## Cells a party may mow, nearest its home first (worked out once a month, or when the land changes).
static func _list(sim, cx: Dictionary, key: String, home: Vector2, reach: float, party: String = "") -> Array:
	if party == "":
		party = key
	var gc: Dictionary = sim.grass_cache
	var lists: Dictionary = gc["lists"]
	var lk := "%s|%d|%.0f|%.0f" % [key, sim.clock.month, home.x, home.y]
	if lists.has(lk):
		return lists[lk]
	for k in lists.keys():
		if str(k).begins_with(key + "|"):
			lists.erase(k)
	var c := cell_m(sim)
	var n := cells_across(sim)
	var o: Vector3 = sim.zone_origin()
	var holder: PackedInt32Array = cx["holder"]
	var mine := (cx["holders"] as Array).find(party)
	var hx := floori((home.x - o.x) / c)
	var hz := floori((home.y - o.z) / c)
	var cells: Array = []
	var offs := _offsets(sim, reach)
	var pasture: Dictionary = sim.Pasture.mowers_off(sim)  # the summer pasture's grass is the herd's (step 53)
	for k in range(0, offs.size(), 2):
		var ix := hx + offs[k]
		var iz := hz + offs[k + 1]
		if ix < 0 or iz < 0 or ix >= n or iz >= n:
			continue
		var idx := ix + iz * n
		var h := int(holder[idx])
		if h != -1 and h != mine:
			continue  # another family's ground
		if pasture.has(idx):
			continue
		# (What a cell grows changes as trees are felled; it's looked at when the list is used, so a game loaded
		# from a save picks the same cells as the one that saved it.)
		cells.append(idx)
	lists[lk] = cells
	return cells


## Cell offsets within a reach, nearest first (dx, dz pairs), worked out once.
static func _offsets(sim, reach: float) -> PackedInt32Array:
	var gc: Dictionary = sim.grass_cache
	var all: Dictionary = gc.get("offsets", {})
	var key := int(reach)
	if all.has(key):
		return all[key]
	var c := cell_m(sim)
	var r := ceili(reach / c)
	var pairs: Array = []
	for dz in range(-r, r + 1):
		for dx in range(-r, r + 1):
			var d := sqrt(float(dx * dx + dz * dz)) * c
			if d <= reach:
				pairs.append([d, dx, dz])
	pairs.sort_custom(func(a, b): return a[0] < b[0])
	var out := PackedInt32Array()
	for p in pairs:
		out.append(int(p[1]))
		out.append(int(p[2]))
	all[key] = out
	gc["offsets"] = all
	return out


static func reach_of(sim, party: String) -> float:
	return float(G(sim).get("reach_m", 400.0) if party == sim.household.id else G(sim).get("families_reach_m", 300.0))


## The nearest standing grass a party can mow: {"x", "z", "grass": idx}, or {} if there's none in reach.
static func site(sim, party: String, home: Vector2, reachable: Callable = Callable()) -> Dictionary:
	if growth(sim) <= 0.0:
		return {}
	var cx := _ctx(sim)
	var min_kg := float(G(sim).get("min_site_kg", 6.0))
	var lst := _list(sim, cx, party, home, reach_of(sim, party))
	# Where today's look along the list starts: the cells before it were cut out earlier today (kept in the save, so a
	# game loaded from it looks where the one that saved it would; looking from the start each time took 2 ms).
	var doy := int(cx["today"])
	var fr: Dictionary = sim.grass.get("from", {})
	var pv: Array = fr.get(party, [])
	var start := int(pv[1]) if pv.size() == 3 and int(pv[0]) == doy and int(pv[2]) == lst.size() else 0
	var first := -1
	for i in range(start, lst.size()):
		var idx := int(lst[i])
		if _standing(cx, idx) < min_kg:
			continue
		if first < 0:
			first = i
		var p := centre(sim, idx)
		if reachable.is_valid() and not bool(reachable.call(p.x, p.y)):
			continue
		fr[party] = [doy, first, lst.size()]
		sim.grass["from"] = fr
		return {"x": snappedf(p.x, 0.1), "z": snappedf(p.y, 0.1), "grass": idx}
	fr[party] = [doy, first if first >= 0 else lst.size(), lst.size()]
	sim.grass["from"] = fr
	return {}


## Standing grass left in a party's reach (kg, as hay), what a full summer grows there, and what's been cut there
## this year.
static func in_reach(sim, party: String, home: Vector2) -> Dictionary:
	var gc: Dictionary = sim.grass_cache
	var ck := "%s|%d|%d|%.0f|%.0f" % [party, sim.clock.total_hours, int(gc.get("mowed", 0)), home.x, home.y]
	var memo: Dictionary = gc.get("reach_memo", {})
	if memo.has(ck):
		return memo[ck]
	var cx := _ctx(sim)
	var left := 0.0
	var full := 0.0
	var cut := 0.0
	var cuts: Dictionary = cx["cut"]
	for idx in _list(sim, cx, party, home, reach_of(sim, party)):
		left += _standing(cx, int(idx))
		full += _full(cx, int(idx))
		if cuts.has(str(idx)):
			cut += float(cuts[str(idx)][0]) / 100.0
	var res := {"standing": left, "full": full, "cut": cut, "growth": float(cx["growth"])}
	if memo.size() > 40:
		memo = {}
	memo[ck] = res
	gc["reach_memo"] = memo
	return res


## A stint of mowing at a site: takes the standing grass from the cells around it, nearest first, up to the
## ground a stint mows (stint_m2, scaled like the hay it would bring) and the hay it can make. Returns the kg.
## With `reckon`, nothing is cut or written: it only says what the stint would bring (step 63: a household weighing
## the grass by its house against the walk to the meadows below).
static func mow(sim, party: String, at: Dictionary, kg_max: float, reckon := false) -> float:
	var start := int(at.get("grass", -1))
	if start < 0 or kg_max <= 0.0:
		return 0.0
	if not reckon:
		_year_to_write(sim)
	var cx := _ctx(sim)
	var holder: PackedInt32Array = cx["holder"]
	var mine := (cx["holders"] as Array).find(party)
	var n := cells_across(sim)
	var c := cell_m(sim)
	var area_left := float(G(sim).get("stint_m2", 600.0)) * kg_max / float(G(sim).get("stint_kg", 150.0))
	var got := 0.0
	var cuts: Dictionary = cx["cut"]
	var today := int(cx["today"])
	if not reckon:
		sim.grass_cache["mowed"] = int(sim.grass_cache.get("mowed", 0)) + 1
	var seen := {start: true}
	var frontier: Array = [start]
	var origin := centre(sim, start)
	var pasture: Dictionary = sim.Pasture.mowers_off(sim)
	while not frontier.is_empty() and area_left > 0.05 and got < kg_max - 0.01:
		# The nearest cell on the edge of what's been looked at.
		var best := 0
		for k in range(1, frontier.size()):
			if centre(sim, int(frontier[k])).distance_squared_to(origin) < centre(sim, int(frontier[best])).distance_squared_to(origin):
				best = k
		var idx := int(frontier[best])
		frontier.remove_at(best)
		var s := _standing(cx, idx)
		# A cell with next to nothing left isn't mown over (it took a whole cell's ground for a gram, and whether a cell
		# had a gram or none could differ in the last digit between a game and the same game saved and loaded).
		if s > 0.05:
			var take := minf(s * minf(area_left / (c * c), 1.0), kg_max - got)
			if take < 0.01:
				# The last sliver of the stint's ground: whether it takes a few grams or none can differ in the last digit
				# between a game and the same game saved and loaded (step 53: a cell "cut" by 0 g, in one and not the other).
				break
			got += take
			area_left -= c * c * take / s
			if not reckon:
				var prev: Array = cuts.get(str(idx), [0, today])
				cuts[str(idx)] = [int(prev[0]) + roundi(take * 100.0), int(prev[1])]
		# Spread to the neighbouring cells this party may cut.
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var ix: int = idx % n + dv.x
			var iz: int = idx / n + dv.y
			if ix < 0 or iz < 0 or ix >= n or iz >= n:
				continue
			var j := ix + iz * n
			if seen.has(j):
				continue
			seen[j] = true
			var h := int(holder[j])
			if (h != -1 and h != mine) or _full(cx, j) <= 0.0 or pasture.has(j):
				continue  # (another family's, bare, or the summer pasture's: step 53)
			if centre(sim, j).distance_to(origin) > 40.0:
				continue  # a stint keeps to one patch
			frontier.append(j)
	if reckon:
		return snappedf(got, 0.1)
	var gr: Dictionary = sim.grass
	var mk: Dictionary = gr.get("made", {})
	mk[party] = snappedf(float(mk.get(party, 0.0)) + got, 0.1)
	gr["made"] = mk
	return snappedf(got, 0.1)


## A day's grazing for a party's cattle: they eat kg (as hay) of the standing grass nearest home, on the party's
## own ground or nobody's, within the pasture reach. Returns what they found; the rest they find in the woods.
static func graze(sim, party: String, home: Vector2, kg: float) -> float:
	if kg <= 0.0 or growth(sim) <= 0.0:
		return 0.0
	var gz: Dictionary = _year_to_write(sim)["grazed"]
	var cx := _ctx(sim)
	var reach := float(G(sim).get("pasture_m", 250.0) if party == sim.household.id else G(sim).get("families_pasture_m", 200.0))
	var got := 0.0
	for idx in _list(sim, cx, party + "~pasture", home, reach, party):
		var s := _standing(cx, int(idx))
		if s < 0.5:
			continue
		var take := minf(s, kg - got)
		gz[str(idx)] = int(gz.get(str(idx), 0)) + roundi(take * 100.0)
		got += take
		if got >= kg - 0.01:
			break
	return snappedf(got, 0.1)


## A day's grazing for the valley's herd on the summer pasture (step 53): kg (as hay) of the standing grass in the
## pasture's cells, in their order (nearest the gate first), coming back to ground that has grown again since. Returns
## {"kg": what it found} and, if it found any, {"x", "z"}: where the herd grazed today.
static func graze_cells(sim, cells: Array, kg: float) -> Dictionary:
	if kg <= 0.0 or growth(sim) <= 0.0:
		return {"kg": 0.0}
	var gz: Dictionary = _year_to_write(sim)["grazed"]
	var cx := _ctx(sim)
	var got := 0.0
	var sx := 0.0
	var sz := 0.0
	for idx in cells:
		var i := int(idx)
		var s := _standing(cx, i)
		if s < 0.5:
			continue
		var take := minf(s, kg - got)
		gz[str(i)] = int(gz.get(str(i), 0)) + roundi(take * 100.0)
		got += take
		var p := centre(sim, i)
		sx += p.x * take
		sz += p.y * take
		if got >= kg - 0.01:
			break
	var out := {"kg": snappedf(got, 0.1)}
	if got > 0.0:
		out["x"] = snappedf(sx / got, 0.1)
		out["z"] = snappedf(sz / got, 0.1)
	return out


## Cells to draw as mown ground, April to October: [x, z, level] (10 for cut wild grass).
static func drawn_cells(sim) -> Array:
	var out: Array = []
	if sim.clock.month < 4 or sim.clock.month > 10:
		return out
	var gr: Dictionary = sim.grass
	if int(gr.get("year", 0)) != int(sim.clock.year):
		return out
	var cx := _ctx(sim)
	var share := float(G(sim).get("cut_drawn_share", 0.5)) * maxf(float(cx["growth"]), 0.5)
	var cuts: Dictionary = gr.get("cut", {})
	for k in cuts:
		var idx := int(k)
		var full := _full(cx, idx)
		if full <= 0.0 or float(cuts[k][0]) / 100.0 < full * share:
			continue
		var p := centre(sim, idx)
		out.append([p.x, p.y, 10])
	# Eaten down by the cattle (and not mown): short grass.
	var gz: Dictionary = gr.get("grazed", {})
	for k in gz:
		if cuts.has(k):
			continue
		var idx := int(k)
		var full := _full(cx, idx)
		if full <= 0.0 or float(gz[k]) / 100.0 < full * share:
			continue
		var p := centre(sim, idx)
		out.append([p.x, p.y, 11])
	return out
