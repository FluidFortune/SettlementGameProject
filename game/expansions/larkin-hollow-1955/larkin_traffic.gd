extends Node
## Everything that drives shares one network: the streets, the freeway's two carriageways, its
## ramps and end pieces, and temporary roadways. It is worked out again whenever something opens.
##
## A car follows one stretch of the network to its end and takes another from there. A stretch that
## leads nowhere (a ramp not yet joined to a road, a length of freeway with no way off) is left
## out, so nothing drives up a ramp it can't come down from. Cars keep to the right.
##
## The same working-out tells the rest of the scenario where roads meet (so sidewalks stop at
## crossings) and which roads are joined to the town (so builders can reach a zone).

const Path = preload("res://expansions/larkin-hollow-1955/larkin_path.gd")

## How far right of the middle a car drives, and how fast (m/s), by kind of road.
const LANE := {"arterial": 2.6, "street": 2.4, "highway": 3.0, "country": 2.3, "boulevard": 7.5, "backroad": 1.9,
	"gravel": 2.2, "frontage": 1.8, "temporary": 2.2}
const SPEED := {"arterial": 12.0, "street": 9.0, "highway": 16.0, "country": 12.0, "boulevard": 13.0, "backroad": 8.0,
	"gravel": 5.0, "frontage": 7.0, "temporary": 6.0}
const FWY_LANE := 7.5
const FWY_SPEED := 24.0
const RAMP_SPEED := 11.0
## How roads rank where they meet: the smaller gives way to the bigger.
const RANK := {"highway": 3, "boulevard": 3, "arterial": 3, "country": 2, "street": 1, "backroad": 1, "gravel": 1,
	"frontage": 1, "temporary": 1}
const SPACE := 2.6  # clear road a car leaves between itself and the one in front
const BRAKE := 4.0
const ACCEL := 2.2
const GAP_TIME := 3.2  # a car giving way wants the bigger road clear for this many seconds
const MERGE_SPEED := 19.0  # how fast a car is going where a merge lane meets the carriageway
const DECK := 7.0

var s  # the scene (larkin.gd)
var pos: Array[Vector2] = []  # where each junction is
var outs: Array = []  # for each junction, the stretches a car can leave it by
var edges: Array = []  # the stretches (see _edge)
var cuts := {}  # road id -> [{s, half}]: where other roads meet it, along its length
var joined := {}  # road or work id -> true when a car from the square can reach it
var live := {}  # ramp or end-piece id -> true when cars can use it
var cars: Array = []
var took := {"exit": 0, "entry": 0, "end": 0}  # times a car has taken each kind of ramp
var stats := {"waits": 0, "unstuck": 0}  # times a car has stopped to give way; cars moved on out of a jam
var ins: Array = []  # for each junction, the stretches that arrive at it
var _real := PackedByteArray()  # 1 where roads really meet, so somebody may have to give way
var _top := PackedInt32Array()  # the biggest road at each junction
var _mixed := PackedByteArray()  # 1 where roads of different sizes meet
var _busy_until := PackedFloat32Array()  # a junction is taken until this moment...
var _busy_car := PackedInt32Array()  # ...by this car
var _rows := {}  # stretch and lane -> the cars on it, front first
var _entries: Array[int] = []  # the ways onto freeways
var _merging := {}  # carriageway stretch -> [[metres short of its end, car length], ...]: cars moving over into it from a merge lane
var _now := 0.0
var dirty := true
var _grid := {}
var _streets: Array[int] = []
var _fwy: Array[int] = []
var _root: Node3D
var _rng := RandomNumberGenerator.new()
var _base := 0  # how many cars the town started with


func mark_dirty() -> void:
	dirty = true


func ensure() -> void:
	if dirty:
		build()


func junction_count() -> int:
	ensure()
	var count := 0
	for o in outs:
		if (o as Array).size() > 0:
			count += 1
	return count


## How many cars are on a kind of stretch just now ("fwy", "exit", "entry", "end", "street").
func cars_on(kind: String) -> int:
	var count := 0
	for c in cars:
		var ei := int(c["e"])
		if ei >= 0 and ei < edges.size() and str(edges[ei]["kind"]) == kind:
			count += 1
	return count


# ---------------------------------------------------------------- working the network out

func build() -> void:
	dirty = false
	pos.clear()
	outs.clear()
	edges.clear()
	cuts.clear()
	joined.clear()
	live.clear()
	_grid.clear()
	_streets.clear()
	_fwy.clear()
	# The ways at street level: open roads, and temporary roadways.
	var ways: Array = []
	for r in s.state["roads"]:
		if s.is_open(r) and LANE.has(str(r["kind"])):
			ways.append(_way(r, str(r["kind"])))
	for it in s.state["works"]:
		if str(it["role"]) == "temporary" and int(it["stage"]) >= 3:
			ways.append(_way(it, "temporary"))
	# Where two cross.
	for i in ways.size():
		var a: Dictionary = ways[i]
		for j in range(i + 1, ways.size()):
			var b: Dictionary = ways[j]
			if not (a["box"] as Rect2).intersects(b["box"]):
				continue
			for x in Path.crossings(a["path"], b["path"]):
				var node := _node(Path.at(a["path"], x.x))
				(a["stops"] as Array).append([x.x, node])
				(b["stops"] as Array).append([x.y, node])
				_cut(a, x.x, b, x.z)
				_cut(b, x.y, a, x.z)
	# Where one ends on another (or just ends).
	for i in ways.size():
		var a: Dictionary = ways[i]
		var line: PackedVector2Array = a["path"]
		(a["stops"] as Array).append([0.0, _join(ways, i, line[0], 3.0, float(a["w"]))])
		(a["stops"] as Array).append([float(a["len"]), _join(ways, i, line[line.size() - 1], 3.0, float(a["w"]))])
	# Where a ramp or an end piece comes down.
	var feet := {}
	for it in s.state["works"]:
		var role := str(it["role"])
		if (role == "ramp" or role == "end") and int(it["stage"]) >= 5:
			var line: PackedVector2Array = s.path(it)
			feet[str(it["id"])] = _join(ways, -1, line[line.size() - 1], 12.0, float(it["w"]))
	# A stretch each way between one junction and the next.
	for a in ways:
		var stops: Array = a["stops"]
		stops.sort_custom(func(x, y): return float(x[0]) < float(y[0]))
		var kind := str(a["kind"])
		var lane: float = LANE[kind]
		var speed: float = SPEED[kind]
		for k in stops.size() - 1:
			var n0 := int(stops[k][1])
			var n1 := int(stops[k + 1][1])
			if n0 == n1 or float(stops[k + 1][0]) - float(stops[k][0]) < 0.5:
				continue
			var p := Path.slice(a["path"], float(stops[k][0]), float(stops[k + 1][0]))
			p[0] = pos[n0]
			p[p.size() - 1] = pos[n1]
			var there := _edge(n0, n1, p, lane, lane, speed, "street", str(a["id"]))
			var back := _edge(n1, n0, Path.reversed(p), lane, lane, speed, "street", str(a["id"]))
			edges[there]["rev"] = back
			edges[back]["rev"] = there
			edges[there]["road"] = kind
			edges[back]["road"] = kind
			edges[there]["at"] = float(stops[k + 1][0])
			edges[back]["at"] = float(stops[k][0])
	for f in s.state["freeways"]:
		_freeway(f, feet)
	# How each stretch ranks where it meets others, and how far short of its end a car waits if it must.
	for e in edges:
		match str(e["kind"]):
			"fwy":
				e["rank"] = 5
				e["lanes"] = 2
			"entry":
				# It waits, if it must, in the merge lane, before it has moved over into the carriageway.
				e["rank"] = 0
				e["stop"] = float(e["m1"]) * 0.6
			"exit":
				e["stop"] = 6.0
			"end":
				var h: PackedFloat32Array = e["h"]
				if h[h.size() - 1] < 0.5:
					e["stop"] = 6.0
				else:
					e["rank"] = 0
			_:
				e["rank"] = int(RANK.get(str(e["road"]), 1))
				e["lanes"] = 2 if str(e["road"]) == "boulevard" else 1
				var half := 0.0
				for cu in cuts.get(str(e["ref"]), []):
					if absf(float(cu["s"]) - float(e["at"])) < 1.5:
						half = maxf(half, float(cu["half"]))
				e["stop"] = minf(half, float(e["len"]) * 0.45)
	# Leave out what leads nowhere. (A street's dead end is fine: you turn round.)
	outs.resize(pos.size())
	for i in outs.size():
		outs[i] = []
	for i in edges.size():
		(outs[int(edges[i]["from"])] as Array).append(i)
	var changed := true
	while changed:
		changed = false
		for e in edges:
			if not bool(e["ok"]) or int(e["rev"]) >= 0:
				continue
			var onward := false
			for o in outs[int(e["to"])]:
				if bool(edges[int(o)]["ok"]):
					onward = true
					break
			if not onward:
				e["ok"] = false
				changed = true
	for i in outs.size():
		outs[i] = (outs[i] as Array).filter(func(o): return bool(edges[int(o)]["ok"]))
	for i in edges.size():
		var e: Dictionary = edges[i]
		if bool(e["ok"]):
			if str(e["kind"]) == "street":
				_streets.append(i)
			elif str(e["kind"]) == "fwy":
				_fwy.append(i)
			else:
				live[str(e["ref"])] = true
	# Who arrives at each junction, and which junctions are real ones (roads meet; somebody gives way).
	var count := pos.size()
	ins.resize(count)
	_real.resize(count)
	_top.resize(count)
	_mixed.resize(count)
	_busy_until.resize(count)
	_busy_car.resize(count)
	for n in count:
		ins[n] = []
		_busy_until[n] = 0.0
		_busy_car[n] = -1
	for i in edges.size():
		if bool(edges[i]["ok"]):
			(ins[int(edges[i]["to"])] as Array).append(i)
	for n in count:
		var arriving: Array = ins[n]
		var hi := 0
		var lo := 99
		for i in arriving:
			hi = maxi(hi, int(edges[int(i)]["rank"]))
			lo = mini(lo, int(edges[int(i)]["rank"]))
		var two_one_ways := arriving.size() == 2 and int(edges[int(arriving[0])]["rev"]) < 0 and int(edges[int(arriving[1])]["rev"]) < 0
		_real[n] = 1 if arriving.size() >= 3 or two_one_ways else 0
		_top[n] = hi
		_mixed[n] = 1 if hi != lo else 0
	# Each way onto a freeway knows the stretch of carriageway it joins.
	_entries.clear()
	for i in edges.size():
		if str(edges[i]["kind"]) == "entry" and bool(edges[i]["ok"]):
			for m in ins[int(edges[i]["to"])]:
				if str(edges[int(m)]["kind"]) == "fwy":
					edges[i]["main"] = int(m)
					_entries.append(i)
	# What a car setting out from the square can reach.
	var root := -1
	var nearest := INF
	for i in pos.size():
		if (outs[i] as Array).size() > 0 and pos[i].distance_to(Vector2(280, 128)) < nearest:
			nearest = pos[i].distance_to(Vector2(280, 128))
			root = i
	if root >= 0:
		var seen := {root: true}
		var queue: Array[int] = [root]
		while not queue.is_empty():
			var n: int = queue.pop_back()
			for o in outs[n]:
				var e: Dictionary = edges[int(o)]
				joined[str(e["ref"])] = true
				if not seen.has(int(e["to"])):
					seen[int(e["to"])] = true
					queue.append(int(e["to"]))
	# An open freeway brings traffic of its own: a car more for each stretch of carriageway that's open.
	if _root != null:
		var fwy_edges := 0
		for e in edges:
			if bool(e["ok"]) and str(e["kind"]) == "fwy":
				fwy_edges += 1
		var extra := mini(40, fwy_edges) - (cars.size() - _base)
		if extra > 0:
			_add_cars(extra, true)
	_reattach()


func _way(rec: Dictionary, kind: String) -> Dictionary:
	var line: PackedVector2Array = s.path(rec)
	var id := str(rec["id"])
	cuts[id] = []
	return {"id": id, "path": line, "len": Path.length(line), "w": float(rec["w"]), "kind": kind,
		"walks": kind in ["arterial", "street", "boulevard"], "box": Path.bounds(line, float(rec["w"]) / 2.0 + 14.0), "stops": []}


## A junction at a place: the one already there, if there is one within a couple of metres.
func _node(p: Vector2) -> int:
	var key := Vector2i(roundi(p.x / 2.0), roundi(p.y / 2.0))
	if _grid.has(key):
		return _grid[key]
	_grid[key] = _add(p)
	return _grid[key]


func _add(p: Vector2) -> int:
	pos.append(p)
	return pos.size() - 1


## Along `way`, the gap other roads' sidewalks and lines leave where `other` meets it.
func _cut(way: Dictionary, d: float, other: Dictionary, sine: float) -> void:
	(cuts[way["id"]] as Array).append({"s": d, "half": (float(other["w"]) / 2.0 + (3.0 if bool(other["walks"]) else 1.0)) / maxf(sine, 0.4)})


## The junction for a road's end (or a ramp's foot) at `point`: on the way it reaches, if it
## comes within `reach` of one's edge; otherwise a junction of its own.
func _join(ways: Array, skip: int, point: Vector2, reach: float, width: float) -> int:
	var best := -1
	var best_off := INF
	var best_d := 0.0
	for j in ways.size():
		if j == skip:
			continue
		var b: Dictionary = ways[j]
		if not (b["box"] as Rect2).has_point(point):
			continue
		var near := Path.nearest(b["path"], point)
		if near.y < float(b["w"]) / 2.0 + reach and near.y < best_off:
			best = j
			best_off = near.y
			best_d = near.x
	if best < 0:
		return _node(point)
	var onto: Dictionary = ways[best]
	var node := _node(Path.at(onto["path"], best_d))
	(onto["stops"] as Array).append([best_d, node])
	(cuts[onto["id"]] as Array).append({"s": best_d, "half": width / 2.0 + 2.0})
	return node


## One stretch, one way. `off0` to `off1` is how far right of the line a car keeps, start to end;
## `h` (one number per point) is how high it is, as a share of the deck's height; empty = on the ground.
func _edge(from: int, to: int, line: PackedVector2Array, off0: float, off1: float, speed: float, kind: String, ref: String, h := PackedFloat32Array()) -> int:
	var cum := PackedFloat32Array()
	var total := 0.0
	cum.append(0.0)
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
		cum.append(total)
	edges.append({"from": from, "to": to, "path": line, "cum": cum, "len": maxf(total, 0.01), "off0": off0, "off1": off1,
		"v": speed, "kind": kind, "ref": ref, "h": h, "rev": -1, "ok": true, "box": Path.bounds(line, 16.0),
		"rank": 1, "stop": 0.0, "lanes": 1, "road": "", "at": 0.0, "m0": 0.0, "v0": speed, "m1": 0.0, "v1": speed})
	return edges.size() - 1


## A freeway: a carriageway each way along the open sections, with the ramps and end pieces that are open.
func _freeway(f: Dictionary, feet: Dictionary) -> void:
	var fid := str(f["id"])
	var rt: Dictionary = s.build.route(fid)
	var line: PackedVector2Array = rt["path"]
	var total: float = rt["len"]
	if line.size() < 2:
		return
	var spans: Array = rt["spans"]
	# Where each carriageway has a junction, by distance along the route. +1 is the right-hand
	# carriageway, which runs the way the route was drawn; -1 runs back.
	var marks := {1: [0.0, total], -1: [0.0, total]}
	for sp in spans:
		(marks[1] as Array).append(float(sp[1]))
		(marks[-1] as Array).append(float(sp[1]))
	var ramps: Array = []
	for it in s.state["works"]:
		if str(it.get("fwy", "")) != fid or str(it["role"]) != "ramp" or int(it["stage"]) < 5:
			continue
		var rp: PackedVector2Array = s.path(it)
		var top := Path.nearest(line, rp[0])
		var foot := Path.nearest(line, rp[rp.size() - 1])
		var cw := int(top.z)
		# A ramp whose foot is further on the way its carriageway is going is a way off; otherwise a way on.
		var leaves := (foot.x - top.x) * cw > 0.0
		var j: Dictionary = s.build.ramp_join(it)
		var d := clampf(top.x + float(j["away"]) * float(j["len"]), 0.0, total)
		(marks[cw] as Array).append(d)
		ramps.append({"it": it, "cw": cw, "exit": leaves, "d": d, "path": rp, "join": j})
	var rows := {1: [], -1: []}  # per carriageway: [[distance, junction], ...]
	for cw: int in [1, -1]:
		var ds: Array = marks[cw]
		ds.sort()
		var row: Array = rows[cw]
		for d in ds:
			if not row.is_empty() and float(d) - float(row[row.size() - 1][0]) < 1.0:
				continue
			var loc := Path.locate(line, float(d))
			row.append([float(d), _add(loc[0] + Vector2(-loc[1].y, loc[1].x) * (FWY_LANE * cw))])
		for k in row.size() - 1:
			var d0 := float(row[k][0])
			var d1 := float(row[k + 1][0])
			if not _open_at(spans, (d0 + d1) / 2.0):
				continue
			var p := Path.slice(line, d0, d1)
			var up := PackedFloat32Array()
			up.resize(p.size())
			up.fill(1.0)
			if cw == 1:
				_edge(int(row[k][1]), int(row[k + 1][1]), p, FWY_LANE, FWY_LANE, FWY_SPEED, "fwy", fid, up)
			else:
				_edge(int(row[k + 1][1]), int(row[k][1]), Path.reversed(p), FWY_LANE, FWY_LANE, FWY_SPEED, "fwy", fid, up)
	for rm in ramps:
		var id := str(rm["it"]["id"])
		var foot_node := int(feet.get(id, -1))
		if foot_node < 0:
			continue
		var cw: int = rm["cw"]
		var rp: PackedVector2Array = rm["path"]
		# From the carriageway, easing out along the merge lane to the ramp's top, and down the ramp to its foot.
		var j: Dictionary = rm["join"]
		var st: Dictionary = Path.stations(j["lane"], 6.0)
		var lane_pts: PackedVector2Array = st["p"]
		var lane_nor: PackedVector2Array = st["n"]
		var lane_at: PackedFloat32Array = st["s"]
		var down := PackedVector2Array()
		var h := PackedFloat32Array()
		for k in range(lane_pts.size() - 1, 0, -1):
			down.append(lane_pts[k] + lane_nor[k] * float(j["out"]) * float(s.build.merge_ease(s.build.RAMP_OUT, FWY_LANE, lane_at[k], float(j["len"]))))
			h.append(1.0)
		var merge := Path.length(down) + (down[down.size() - 1].distance_to(rp[0]) if not down.is_empty() else 0.0)
		var run := 0.0
		var ramp_len := maxf(Path.length(rp), 0.01)
		for i in rp.size():
			if i > 0:
				run += rp[i - 1].distance_to(rp[i])
			down.append(rp[i])
			h.append(1.0 - run / ramp_len)
		down[down.size() - 1] = pos[foot_node]
		var on_deck := _mark(rows[cw], float(rm["d"]))
		if bool(rm["exit"]):
			# It slows along the lane from the carriageway's speed to the ramp's.
			var ei := _edge(on_deck, foot_node, down, 0.0, 0.0, RAMP_SPEED, "exit", id, h)
			edges[ei]["m0"] = merge
			edges[ei]["v0"] = FWY_SPEED
		else:
			# It gathers speed along the lane before it moves over.
			h.reverse()
			var ei := _edge(foot_node, on_deck, Path.reversed(down), 0.0, 0.0, RAMP_SPEED, "entry", id, h)
			edges[ei]["m1"] = merge
			edges[ei]["v1"] = MERGE_SPEED
	for it in s.state["works"]:
		if str(it.get("fwy", "")) != fid or str(it["role"]) != "end" or int(it["stage"]) < 5:
			continue
		var id := str(it["id"])
		var foot_node := int(feet.get(id, -1))
		if foot_node < 0:
			continue
		var down: PackedVector2Array = (s.path(it) as PackedVector2Array).duplicate()
		var far := Path.nearest(line, down[0]).x > total / 2.0
		var h := PackedFloat32Array()
		var run := 0.0
		var end_len := maxf(Path.length(down), 0.01)
		for i in down.size():
			if i > 0:
				run += down[i - 1].distance_to(down[i])
			h.append(1.0 - run / end_len)
		down[down.size() - 1] = pos[foot_node]
		var back := h.duplicate()
		back.reverse()
		# The carriageway that arrives at this end comes down it; the other one starts up it.
		var arriving := 1 if far else -1
		var top_d := total if far else 0.0
		# Coming down it a car slows from the carriageway's speed; going up it gathers speed before the top.
		var going_down := _edge(_mark(rows[arriving], top_d), foot_node, down, FWY_LANE, 2.2, RAMP_SPEED, "end", id, h)
		edges[going_down]["m0"] = minf(60.0, end_len * 0.5)
		edges[going_down]["v0"] = FWY_SPEED
		var going_up := _edge(foot_node, _mark(rows[-arriving], top_d), Path.reversed(down), 2.2, FWY_LANE, RAMP_SPEED, "end", id, back)
		edges[going_up]["m1"] = minf(60.0, end_len * 0.5)
		edges[going_up]["v1"] = MERGE_SPEED


func _open_at(spans: Array, d: float) -> bool:
	for sp in spans:
		if d >= float(sp[0]) and d <= float(sp[1]):
			return int(sp[2]["stage"]) >= 6
	return false


## The junction on a carriageway nearest a distance along the route.
func _mark(row: Array, d: float) -> int:
	var best := -1
	var gap := INF
	for m in row:
		if absf(float(m[0]) - d) < gap:
			gap = absf(float(m[0]) - d)
			best = int(m[1])
	return best


# ---------------------------------------------------------------- the cars

func spawn(count: int) -> void:
	_root = Node3D.new()
	_root.name = "Traffic"
	add_child(_root)
	_rng.seed = 9
	_add_cars(count)
	_base = count
	dirty = true
	ensure()
	for c in cars:
		_place(c)
		_put(c, 0.0)


## More cars. About a third of all cars are fond of the freeway: they take a way on when they pass
## one and stay on longer, so a freeway that's open is a freeway with traffic on it.
func _add_cars(count: int, fond := false) -> void:
	var kinds: Array = []
	var total := 0.0
	for v in s.vehicles["vehicles"]:
		if float(v.get("share", 0.0)) > 0.0 and str(v["id"]) != "tractor":
			kinds.append(v)
			total += float(v["share"])
	for k in count:
		var pick := _rng.randf() * total
		var kind: Dictionary = kinds[0]
		for v in kinds:
			pick -= float(v["share"])
			if pick <= 0.0:
				kind = v
				break
		var cols: Array = kind.get("colors", ["cream"])
		var node: Node3D = s._car_node(s.CAR_COLORS.get(str(cols[_rng.randi() % cols.size()]), Color.WHITE), float((kind["size_m"] as Array)[0]))
		node.visible = false
		_root.add_child(node)
		var pace := _rng.randf_range(0.75, 1.15) * minf(1.0, float(kind.get("top_speed_kmh", 80)) / 80.0)
		# "lane": on a road with two lanes each way, the quicker cars keep to the inner one.
		cars.append({"id": cars.size(), "node": node, "e": -1, "d": 0.0, "v": 0.0, "next": -1, "fond": fond or _rng.randf() < 0.3,
			"fresh": fond, "f": pace, "lane": 1 if pace > 0.97 else 0, "lat": 0.0, "len": float((kind["size_m"] as Array)[0]),
			"wait": 0.0, "still": 0.0, "turn": false})


## Somewhere on a street, anywhere in town (a car new to the freeway's traffic starts on the freeway).
func _place(c: Dictionary) -> void:
	c["next"] = -1
	c["wait"] = 0.0
	c["still"] = 0.0
	var on: Array[int] = _streets
	if bool(c.get("fresh", false)) and not _fwy.is_empty():
		c.erase("fresh")
		on = _fwy
	if on.is_empty():
		c["e"] = -1
		(c["node"] as Node3D).visible = false
		return
	c["e"] = on[_rng.randi() % on.size()]
	var e: Dictionary = edges[int(c["e"])]
	c["d"] = _rng.randf() * float(e["len"])
	c["v"] = float(e["v"]) * float(c["f"]) * 0.5
	(c["node"] as Node3D).visible = true


## One moment of traffic. Each car keeps clear of the one in front, slows for the Kettle in its
## way, and at the end of its stretch waits its turn: for room beyond, for a junction to be clear,
## and for a gap on a bigger road before pulling out onto it.
func step(delta: float) -> void:
	ensure()
	if edges.is_empty():
		return
	_now += delta
	_rows.clear()
	for c in cars:
		var ei := int(c["e"])
		if ei < 0 or ei >= edges.size() or not bool(edges[ei]["ok"]):
			_place(c)
			ei = int(c["e"])
			if ei < 0:
				continue
		var key := _key(ei, int(c["lane"]))
		if not _rows.has(key):
			_rows[key] = []
		(_rows[key] as Array).append(c)
	for key in _rows:
		(_rows[key] as Array).sort_custom(func(a, b): return float(a["d"]) > float(b["d"]))
	# Cars moving over from a merge lane are in the slow lane's way from then on: those behind them there hold back.
	_merging.clear()
	for ei in _entries:
		var e: Dictionary = edges[ei]
		for c in _rows.get(ei * 2, []):
			var left := float(e["len"]) - float(c["d"])
			if left < float(e["m1"]) * 0.4:
				if not _merging.has(int(e["main"])):
					_merging[int(e["main"])] = []
				(_merging[int(e["main"])] as Array).append([left, float(c["len"])])
	var kettle: Node3D = s.kettle
	for key in _rows:
		var row: Array = _rows[key]
		for i in row.size():
			_drive(row[i], row[i - 1] if i > 0 else {}, kettle, delta)


## How much room the Kettle would have at `p` facing `heading`, `y` up (negative: it would be in a car). Each car is
## taken as two circles along it, the Kettle too (owner, 19 Dec: "the Kettle literally drives THROUGH traffic").
func room_at(p: Vector2, heading: Vector2, y: float) -> float:
	var least := INF
	for c in cars:
		var node: Node3D = c["node"]
		if node == null or absf(node.position.y - y) > 3.0:
			continue
		var at := Vector2(node.position.x, node.position.z)
		if at.distance_squared_to(p) > 144.0:
			continue
		var f := Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
		var half := maxf(float(c["len"]) / 2.0 - 1.05, 0.2)
		for u in [-1.5, 1.5]:
			for v in [-half, half]:
				least = minf(least, (p + heading * u).distance_to(at + f * v) - 2.1)
	return least


## The cars on one stretch share a row; on a stretch with two lanes each way, each lane has its own.
func _key(ei: int, lane: int) -> int:
	return ei * 2 + (lane if int(edges[ei]["lanes"]) == 2 else 0)


func _drive(c: Dictionary, leader: Dictionary, kettle: Node3D, delta: float) -> void:
	var ei := int(c["e"])
	var e: Dictionary = edges[ei]
	var d := float(c["d"])
	var v := float(c["v"])
	var room := INF  # how much road it has before it must be stopped
	var go := true  # may it carry on past the end of this stretch?
	var behind := not leader.is_empty() and int(leader["e"]) == ei
	if behind:
		room = float(leader["d"]) - d - SPACE - (float(leader["len"]) + float(c["len"])) / 2.0
	else:
		var look := _ahead(c, e, d)
		room = look.x
		go = look.y > 0.5
	if int(c["lane"]) == 0 and _merging.has(ei):
		for g in _merging[ei]:
			var gap := float(e["len"]) - d - float(g[0])
			if gap > 0.0:
				room = minf(room, gap - SPACE - (float(g[1]) + float(c["len"])) / 2.0)
	var node: Node3D = c["node"]
	if kettle != null and kettle.visible and absf(kettle.position.y - node.position.y) < 3.0:
		var rel := Vector2(kettle.position.x - node.position.x, kettle.position.z - node.position.z)
		var heading := Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
		var along := rel.dot(heading)
		if along > 0.0 and along < 70.0 and absf(rel.cross(heading)) < 2.3:
			room = minf(room, along - 4.2 - float(c["len"]) / 2.0)
	var want := _speed(e, d) * float(c["f"])
	if bool(c["turn"]) and float(e["len"]) - d < 16.0:
		want = minf(want, 4.5)  # slow for the corner
	var target := minf(want, sqrt(2.0 * BRAKE * maxf(room, 0.0)))
	v = move_toward(v, target, (ACCEL if target > v else BRAKE * 2.5) * delta)
	if room <= 0.0:
		v = 0.0
	d += v * delta
	if v < 0.3:
		c["still"] = float(c["still"]) + delta
		if not go and not behind:
			if float(c["wait"]) == 0.0:
				stats["waits"] = int(stats["waits"]) + 1
			c["wait"] = float(c["wait"]) + delta
	else:
		c["still"] = 0.0
	if float(c["still"]) > 45.0:
		# A jam that isn't clearing: this one turns off and is next seen somewhere else.
		stats["unstuck"] = int(stats["unstuck"]) + 1
		_place(c)
		_put(c, 0.0)
		return
	if d >= float(e["len"]):
		var next := int(c["next"])
		if go and not behind and next >= 0:
			d -= float(e["len"])
			c["e"] = next
			c["next"] = -1
			c["wait"] = 0.0
			var kind := str(edges[next]["kind"])
			if took.has(kind):
				took[kind] = int(took[kind]) + 1
		else:
			d = float(e["len"]) - 0.01
			v = 0.0
	c["d"] = d
	c["v"] = v
	_put(c, delta)


## For the front car on a stretch: (how much road it has before it must be stopped, 1 if it may
## carry on past the end). It settles here which way it will go next.
func _ahead(c: Dictionary, e: Dictionary, d: float) -> Vector2:
	var to_end := float(e["len"]) - d
	var next := int(c["next"])
	if next < 0 or next >= edges.size() or not bool(edges[next]["ok"]) or int(edges[next]["from"]) != int(e["to"]):
		next = _choose(int(c["e"]), bool(c["fond"]))
		c["next"] = next
		c["turn"] = false
		if next >= 0:
			var here: PackedVector2Array = e["path"]
			var there: PackedVector2Array = edges[next]["path"]
			c["turn"] = (here[here.size() - 1] - here[here.size() - 2]).normalized().dot((there[1] - there[0]).normalized()) < 0.8
	if next < 0:
		return Vector2(to_end - 1.0, 0.0)
	# Two lanes into one (the end of a freeway, a boulevard into a street, the fast lane to a way
	# off): the cars in the two lanes take turns, whoever is ahead going first.
	if int(e["lanes"]) == 2 and int(edges[next]["lanes"]) == 1 and to_end < 40.0:
		var mine := int(c["lane"])
		var leaving := str(e["kind"]) == "fwy" and str(edges[next]["kind"]) == "exit"
		if not leaving or mine == 1:
			for other in _rows.get(int(c["e"]) * 2 + (1 - mine), []):
				var gap := float(other["d"]) - d  # how far ahead the other lane's car is
				if gap > 14.0:
					continue
				if gap < -16.0:
					break
				if gap > 0.5 or (absf(gap) <= 0.5 and mine == 1):
					return Vector2(minf(to_end - 0.3, gap - SPACE - (float(other["len"]) + float(c["len"])) / 2.0), 0.0)
				if leaving:
					# Somebody in the slow lane is alongside: rather than cut across them, it stays on the freeway.
					for o in outs[int(e["to"])]:
						if str(edges[int(o)]["kind"]) == "fwy":
							next = int(o)
							c["next"] = next
							c["turn"] = false
					break
	var stop := float(e["stop"])
	# Room on the stretch it's going to: it doesn't pull out into the back of a queue.
	var beyond := INF
	var row: Array = _rows.get(_key(next, int(c["lane"])), [])
	if not row.is_empty():
		var last: Dictionary = row[row.size() - 1]
		if int(last["e"]) == next:
			beyond = float(last["d"]) - SPACE - (float(last["len"]) + float(c["len"])) / 2.0
	if beyond < 0.0:
		# No room there yet. It waits at its line; or, if it's already past it, closes up behind whoever is in the way.
		return Vector2(to_end - stop if to_end >= stop - 1.0 else maxf(to_end + beyond, 0.0), 0.0)
	var node := int(e["to"])
	if _real[node] == 0 or to_end < stop - 1.0 or _may_cross(c, e, node, to_end - stop):
		return Vector2(to_end + beyond, 1.0)
	return Vector2(maxf(to_end - stop, 0.0), 0.0)


## The speed a stretch is driven at, `d` along it: a way off the freeway starts at the
## carriageway's speed and slows along its merge lane; a way on gathers speed along its own.
func _speed(e: Dictionary, d: float) -> float:
	var v := float(e["v"])
	if float(e["m0"]) > 0.0 and d < float(e["m0"]):
		return lerpf(float(e["v0"]), v, d / float(e["m0"]))
	var left := float(e["len"]) - d
	if float(e["m1"]) > 0.0 and left < float(e["m1"]):
		return lerpf(float(e["v1"]), v, left / float(e["m1"]))
	return v


## May this car cross the junction at the end of its stretch now? Not while another is crossing;
## and from a smaller road, not until the bigger road is clear for a few seconds (the Kettle
## coming along it counts). Where equal roads meet it's one at a time, first come first served.
func _may_cross(c: Dictionary, e: Dictionary, node: int, to_line: float) -> bool:
	if str(e["kind"]) == "entry":
		return float(c["wait"]) > 12.0 or _may_merge(c, e, node)
	var id := int(c["id"])
	if _now < _busy_until[node] and _busy_car[node] != id:
		return false
	var rank := int(e["rank"])
	var minor := _mixed[node] == 1 and rank < _top[node]
	if minor and float(c["wait"]) < 9.0:
		for m in ins[node]:
			var main: Dictionary = edges[int(m)]
			if int(main["rank"]) <= rank:
				continue
			for lane in int(main["lanes"]):
				for other in _rows.get(int(m) * 2 + lane, []):
					var v_other := float(other["v"])
					if v_other > 0.5 and float(main["len"]) - float(other["d"]) < v_other * GAP_TIME + 4.0:
						return false
		if _kettle_coming(node, GAP_TIME):
			return false
	# Its turn. Once it's about to cross it holds the junction until it's through.
	if (minor or _mixed[node] == 0) and to_line < maxf(float(c["v"]), 2.0) * 0.8 + 1.0:
		_busy_until[node] = _now + (maxf(to_line, 0.0) + float(e["stop"]) + 10.0) / maxf(float(e["v"]) * 0.6, 3.0)
		_busy_car[node] = id
	return true


## Is the Kettle being driven towards a junction, and near enough to be there within `time` seconds?
func _kettle_coming(node: int, time: float) -> bool:
	var kettle: Node3D = s.kettle
	var speed := absf(float(s.kettle_speed))
	if kettle == null or not kettle.visible or speed < 2.0:
		return false
	var to := pos[node] - Vector2(kettle.position.x, kettle.position.z)
	var heading := Vector2(-sin(kettle.rotation.y), -cos(kettle.rotation.y)) * signf(float(s.kettle_speed))
	return to.length() < speed * time + 8.0 and to.normalized().dot(heading) > 0.7


## May this car, in a merge lane, move over into the carriageway? It works out when it will be
## moving across and when it will be in, and goes only if no car on the carriageway would be
## alongside it then, or close behind it as it arrives.
func _may_merge(c: Dictionary, e: Dictionary, node: int) -> bool:
	var to_node := float(e["len"]) - float(c["d"])
	var across := float(e["m1"]) * 0.4  # it is moving over for the last of the lane
	var top := MERGE_SPEED * float(c["f"])
	var t_in := _time_to(to_node, float(c["v"]), top)
	var t_over := _time_to(maxf(to_node - across, 0.0), float(c["v"]), top)
	var reach := FWY_SPEED * 1.2 * t_in + 40.0
	var from := node
	var base := 0.0
	while base < reach:
		var main := -1
		for m in ins[from]:
			if str(edges[int(m)]["kind"]) == "fwy":
				main = int(m)
		if main < 0:
			break
		var me: Dictionary = edges[main]
		for lane in 2:
			if lane == 1 and int(c["lane"]) == 0:
				continue  # it is only going as far as the slow lane
			for other in _rows.get(main * 2 + lane, []):
				var back := base + float(me["len"]) - float(other["d"])  # how far short of the junction the other car is
				var v_other := float(other["v"])
				var gap_over := back - v_other * t_over - minf(across, to_node)  # ahead of the other car (+) when this one starts across
				var gap_in := back - v_other * t_in  # and when this one is in
				if gap_over * gap_in < 0.0 or absf(gap_over) < 9.0 or (gap_in > -9.0 and gap_in < 22.0):
					return false
		base += float(me["len"])
		from = int(me["from"])
	var kettle: Node3D = s.kettle
	if kettle != null and kettle.visible and absf(float(s.kettle_speed)) > 2.0 and _kettle_coming(node, t_in + 1.5):
		return false
	return true


## How long to cover a distance, starting at speed v and gathering speed up to `top`.
func _time_to(dist: float, v: float, top: float) -> float:
	if dist <= 0.0:
		return 0.0
	if v >= top:
		return dist / maxf(v, 1.0)
	var t_gain := (top - v) / ACCEL
	var d_gain := v * t_gain + 0.5 * ACCEL * t_gain * t_gain
	if d_gain >= dist:
		return (-v + sqrt(v * v + 2.0 * ACCEL * dist)) / ACCEL
	return t_gain + (dist - d_gain) / top


## Which way at the end of a stretch. Not back the way it came unless there's nothing else. A car
## fond of the freeway takes a way onto it when it passes one, and mostly stays on past a way off.
func _choose(ei: int, fond: bool) -> int:
	var e: Dictionary = edges[ei]
	var options: Array = outs[int(e["to"])]
	var weights: Array[float] = []
	var total := 0.0
	var from_kind := str(e["kind"])
	for o in options:
		var kind := str(edges[int(o)]["kind"])
		var w := 1.0
		if int(o) == int(e["rev"]):
			w = 0.0 if options.size() > 1 else 1.0
		elif kind == "entry" or (kind == "end" and from_kind == "street"):
			w = 14.0 if fond else 1.2
		elif kind == "end" and from_kind == "end":
			w = (10.0 if fond else 0.05) if options.size() > 1 else 1.0  # back up the end piece it just came down
		elif kind == "exit":
			w = 0.2 if fond else 0.9
		weights.append(w)
		total += w
	if total <= 0.0:
		return -1
	var pick := _rng.randf() * total
	for i in options.size():
		pick -= weights[i]
		if pick <= 0.0:
			return int(options[i])
	return int(options[options.size() - 1])


## Puts a car where it is on its stretch. On a road with two lanes each way it eases over to its lane.
func _put(c: Dictionary, delta: float) -> void:
	var ei := int(c["e"])
	if ei < 0:
		return
	var e: Dictionary = edges[ei]
	var line: PackedVector2Array = e["path"]
	var cum: PackedFloat32Array = e["cum"]
	var d := float(c["d"])
	var i := 0
	while i < cum.size() - 2 and cum[i + 1] < d:
		i += 1
	var t := clampf((d - cum[i]) / maxf(cum[i + 1] - cum[i], 0.001), 0.0, 1.0)
	var mid := line[i].lerp(line[i + 1], t)
	var dir := (line[i + 1] - line[i]).normalized()
	var lane_want := 0.0
	if int(e["lanes"]) == 2:
		lane_want = -2.6 if int(c["lane"]) == 1 else 1.4
	c["lat"] = lane_want if delta <= 0.0 else move_toward(float(c["lat"]), lane_want, 1.8 * delta)
	var p := mid + Vector2(-dir.y, dir.x) * (lerpf(float(e["off0"]), float(e["off1"]), d / float(e["len"])) + float(c["lat"]))
	var h: PackedFloat32Array = e["h"]
	var y: float = s.road_y(p)
	if not h.is_empty():
		y = float(s.ground(mid.x, mid.y)) + DECK * lerpf(h[i], h[i + 1], t) + 0.16
	var node: Node3D = c["node"]
	node.position = Vector3(p.x, y + 0.01, p.y)
	var facing := atan2(-dir.x, -dir.y)
	node.rotation.y = facing if delta <= 0.0 else lerp_angle(node.rotation.y, facing, minf(1.0, delta * 9.0))


## After the network is worked out again: each car carries on along whatever it was on.
func _reattach() -> void:
	for c in cars:
		var node: Node3D = c["node"]
		c["next"] = -1
		if not node.visible:
			_place(c)
			_put(c, 0.0)
			continue
		var p := Vector2(node.position.x, node.position.z)
		var heading := Vector2(-sin(node.rotation.y), -cos(node.rotation.y))
		var best := -1
		var best_off := 14.0
		var best_d := 0.0
		for i in edges.size():
			var e: Dictionary = edges[i]
			if not bool(e["ok"]) or not (e["box"] as Rect2).has_point(p):
				continue
			var near := Path.nearest(e["path"], p)
			if near.y >= best_off or Path.locate(e["path"], near.x)[1].dot(heading) < 0.3:
				continue
			var high := not (e["h"] as PackedFloat32Array).is_empty()
			if high != (node.position.y - float(s.ground(p.x, p.y)) > 1.5):
				continue
			best = i
			best_off = near.y
			best_d = near.x
		if best < 0:
			_place(c)
			_put(c, 0.0)
		else:
			c["e"] = best
			c["d"] = best_d
