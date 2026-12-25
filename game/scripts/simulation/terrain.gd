extends RefCounted
## The shape of the land in a zone: a valley with a creek along its floor.
## Pure maths, no meshes, so the simulation (floods, building heights) and
## the world (drawing it) share exactly the same ground.
##
## Across the valley, from the creek outwards:
##   channel (the creek bed) → banks → a gently rising floodplain →
##   a terrace step up → hillsides, with some lumpiness away from the water.
## Down the valley (+z) the creek bed falls gently.
## Parameters come from the zone's "terrain" entry in data/world/region.json.
##
## Beyond the zone's edge the land goes on (step 61: the country round the valley; setup_country). Inside the zone
## nothing of that is used: the valley's ground is exactly what it always was, to the last digit. Beyond the edge
## the same valley carries on, and over some distance the country's own shape takes hold: the hillsides ease into
## uplands with broad hills and hollows, the creek's general line bends, and the valley floor widens and narrows
## by the reach (the meadows below; the floor closing toward the narrows above).

var origin := Vector3.ZERO
var size := 256.0
## Where the valley's shape is measured from (fixed, so the land doesn't move
## when the zone's edges do): the creek's meander and the bed's fall.
var anchor := Vector3.ZERO
var bed_reference_z := 128.0
var creek_base_x := 110.0
var creek_amplitude := 15.0
var creek_wavelength := 30.0
var bed_at_middle := -1.4
var bed_slope := 0.01
var channel_half_width := 1.75
var bank_height := 1.3
var floodplain_rise := 0.03
var terrace_at := 34.0
var terrace_height := 2.0
var hill_slope := 0.09
var noise_amplitude := 1.2
var noise := FastNoiseLite.new()

## The country beyond the zone (region.json, "country" → "shape"). Off until setup_country().
var country_on := false
var country_min := Vector2.ZERO  # the corner of all the region's squares together (x, z)
var country_max := Vector2.ZERO
var blend_m := 150.0
var hill_ease_m := 900.0
var relief := FastNoiseLite.new()
var relief_amplitude := 26.0
var rise_north := 0.012
var bend_north := 120.0
var bend_south := -140.0
var bend_over := 768.0
var narrows_by := 14.0
var narrows_over := Vector2(200.0, 700.0)
var upper_flat := 45.0
var upper_flat_over: Array = [120.0, 220.0, 330.0, 430.0]
var meadows := 170.0
var meadows_over := Vector2(300.0, 520.0)
var meadows_rise := 0.01


func setup(zone: Dictionary) -> void:
	var o: Dictionary = zone.get("origin", {})
	origin = Vector3(float(o.get("x", 0)), 0.0, float(o.get("z", 0)))
	size = float(zone.get("size_m", 256))
	var t: Dictionary = zone.get("terrain", {})
	var a: Dictionary = t.get("anchor", o)
	anchor = Vector3(float(a.get("x", 0)), 0.0, float(a.get("z", 0)))
	bed_reference_z = float(t.get("bed_reference_z", anchor.z + size / 2.0))
	var c: Dictionary = t.get("creek", {})
	creek_base_x = float(c.get("base_x", creek_base_x))
	creek_amplitude = float(c.get("amplitude", creek_amplitude))
	creek_wavelength = float(c.get("wavelength", creek_wavelength))
	bed_at_middle = float(c.get("bed_at_middle", bed_at_middle))
	bed_slope = float(c.get("bed_slope", bed_slope))
	channel_half_width = float(c.get("channel_width", channel_half_width * 2.0)) / 2.0
	bank_height = float(c.get("bank_height", bank_height))
	floodplain_rise = float(t.get("floodplain_rise", floodplain_rise))
	terrace_at = float(t.get("terrace_at", terrace_at))
	terrace_height = float(t.get("terrace_height", terrace_height))
	hill_slope = float(t.get("hill_slope", hill_slope))
	noise_amplitude = float(t.get("noise_amplitude", noise_amplitude))
	noise.seed = int(t.get("seed", 77))
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = float(t.get("noise_frequency", 0.012))
	noise.fractal_octaves = 3


## The country round the zone: every square of the region together, and how the land goes on beyond the valley's
## edge. Changes nothing inside the zone.
func setup_country(region: Dictionary) -> void:
	var c: Dictionary = region.get("country", {})
	var zones: Array = region.get("zones", [])
	if c.is_empty() or zones.size() < 2:
		country_on = false
		return
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for z in zones:
		var o: Dictionary = z.get("origin", {})
		var zs := float(z.get("size_m", 0))
		lo = Vector2(minf(lo.x, float(o.get("x", 0))), minf(lo.y, float(o.get("z", 0))))
		hi = Vector2(maxf(hi.x, float(o.get("x", 0)) + zs), maxf(hi.y, float(o.get("z", 0)) + zs))
	country_min = lo
	country_max = hi
	var sh: Dictionary = c.get("shape", {})
	blend_m = float(sh.get("blend_m", blend_m))
	hill_ease_m = float(sh.get("hill_ease_m", hill_ease_m))
	rise_north = float(sh.get("rise_north_per_m", rise_north))
	var r: Dictionary = sh.get("relief", {})
	relief.seed = int(r.get("seed", 1828))
	relief.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	relief.frequency = float(r.get("frequency", 0.0022))
	relief.fractal_octaves = int(r.get("octaves", 3))
	relief_amplitude = float(r.get("amplitude_m", relief_amplitude))
	var b: Dictionary = sh.get("creek_bend", {})
	bend_north = float(b.get("north_m", bend_north))
	bend_south = float(b.get("south_m", bend_south))
	bend_over = maxf(float(b.get("over_m", bend_over)), 1.0)
	var f: Dictionary = sh.get("floor", {})
	narrows_by = float(f.get("narrows_by_m", narrows_by))
	var no: Array = f.get("narrows_over", [narrows_over.x, narrows_over.y])
	narrows_over = Vector2(float(no[0]), float(no[1]))
	upper_flat = float(f.get("upper_flat_m", upper_flat))
	upper_flat_over = (f.get("upper_flat_over", upper_flat_over) as Array).map(func(v): return float(v))
	meadows = float(f.get("meadows_m", meadows))
	var mo: Array = f.get("meadows_over", [meadows_over.x, meadows_over.y])
	meadows_over = Vector2(float(mo[0]), float(mo[1]))
	meadows_rise = float(f.get("meadows_rise", meadows_rise))
	country_on = true


## How far a point is outside the zone, in metres (0 inside it and on its edge).
func beyond(x: float, z: float) -> float:
	var dx := maxf(maxf(origin.x - x, x - (origin.x + size)), 0.0)
	var dz := maxf(maxf(origin.z - z, z - (origin.z + size)), 0.0)
	return sqrt(dx * dx + dz * dz)


## The bend of the creek's general line beyond the zone's north and south edges (metres east), and its slope.
func _bend(z: float) -> float:
	var north := origin.z - z
	if north > 0.0:
		var s := clampf(north / bend_over, 0.0, 1.0)
		return bend_north * s * s * (3.0 - 2.0 * s)
	var south := z - (origin.z + size)
	if south > 0.0:
		var s2 := clampf(south / bend_over, 0.0, 1.0)
		return bend_south * s2 * s2 * (3.0 - 2.0 * s2)
	return 0.0


func _bend_slope(z: float) -> float:
	var north := origin.z - z
	if north > 0.0 and north < bend_over:
		var s := north / bend_over
		return -bend_north * 6.0 * s * (1.0 - s) / bend_over
	var south := z - (origin.z + size)
	if south > 0.0 and south < bend_over:
		var s2 := south / bend_over
		return bend_south * 6.0 * s2 * (1.0 - s2) / bend_over
	return 0.0


## How much wider (or narrower) than in the valley the valley floor is at this reach, at full strength, and how
## gently it rises there. North of the zone: a flat just above the valley, then the floor closing in. South: a
## narrow reach, then the meadows below.
func floor_change(z: float) -> float:
	var north := origin.z - z
	if north > 0.0:
		var flat: float = upper_flat * smoothstep(upper_flat_over[0], upper_flat_over[1], north) * (1.0 - smoothstep(upper_flat_over[2], upper_flat_over[3], north))
		return flat - narrows_by * smoothstep(narrows_over.x, narrows_over.y, north)
	var south := z - (origin.z + size)
	if south > 0.0:
		return meadows * smoothstep(meadows_over.x, meadows_over.y, south)
	return 0.0


## How far out from the creek the valley floor reaches at a point (the terrace step): terrace_at in the zone, and
## by the reach beyond it.
func floor_width(x: float, z: float) -> float:
	if not country_on:
		return terrace_at
	return terrace_at + floor_change(z) * smoothstep(0.0, blend_m, beyond(x, z))


## The ground beyond the zone's edge. On the edge itself it is the valley's own ground exactly; the country's shape
## takes hold over blend_m.
func _country_height(x: float, z: float) -> float:
	var w := smoothstep(0.0, blend_m, beyond(x, z))
	var d0 := distance_to_creek(x, z)
	var b := bed(z)
	var cw := channel_half_width
	if d0 <= cw:
		return b + 0.2 * (d0 / cw) * (d0 / cw)
	var bank := b + bank_height
	if d0 <= cw + 1.5:
		return lerpf(b + 0.2, bank, smoothstep(0.0, 1.0, (d0 - cw) / 1.5))
	# Far from the creek the land is measured from the creek's general line, not from each of its windings (which
	# in the valley leave ribs up the hillsides that would grow with distance).
	var general := anchor.x + creek_base_x + _bend(z)
	var d := lerpf(d0, absf(x - general), w * smoothstep(40.0, 200.0, d0))
	var change := floor_change(z)
	var flat := terrace_at + change * w
	var rise := lerpf(floodplain_rise, meadows_rise, w * clampf(change / maxf(meadows, 1.0), 0.0, 1.0))
	var h := bank + (minf(d, flat) - cw - 1.5) * rise + maxf(d - flat, 0.0) * floodplain_rise
	h += terrace_height * smoothstep(flat - 4.0, flat + 4.0, d)
	if d > flat:
		var up := d - flat
		var eased := hill_slope * hill_ease_m * (1.0 - exp(-up / hill_ease_m))
		h += lerpf(up * hill_slope, eased, w)
		var away := clampf(up / 150.0, 0.0, 1.0)
		h += relief.get_noise_2d(x, z) * relief_amplitude * w * away
		h += rise_north * maxf(origin.z - z, 0.0) * w * away
	h += noise.get_noise_2d(x, z) * noise_amplitude * clampf((d - 6.0) / 20.0, 0.0, 1.0)
	return h


## Creek centre line (region x) at a given region z.
func creek_x(z: float) -> float:
	var x := anchor.x + creek_base_x + creek_amplitude * sin((z - anchor.z) / creek_wavelength)
	if country_on and (z < origin.z or z > origin.z + size):
		x += _bend(z)  # (beyond the valley the creek's general line bends: step 61)
	return x


## Height of the creek bed at a given z.
func bed(z: float) -> float:
	return bed_at_middle - bed_slope * (z - bed_reference_z)


## Height of the bank tops at a given z: above this, the creek floods.
func bank_top(z: float) -> float:
	return bed(z) + bank_height


## Horizontal distance from the creek's centre line.
func distance_to_creek(x: float, z: float) -> float:
	var slope := creek_amplitude / creek_wavelength * cos((z - anchor.z) / creek_wavelength)
	if country_on and (z < origin.z or z > origin.z + size):
		slope += _bend_slope(z)
	return absf(x - creek_x(z)) / sqrt(1.0 + slope * slope)


func height(x: float, z: float) -> float:
	if country_on and (x < origin.x or z < origin.z or x > origin.x + size or z > origin.z + size):
		return _country_height(x, z)  # the land round the valley (step 61); inside it, as it always was:
	var d := distance_to_creek(x, z)
	var b := bed(z)
	var w := channel_half_width
	if d <= w:
		return b + 0.2 * (d / w) * (d / w)
	var bank := b + bank_height
	if d <= w + 1.5:
		return lerpf(b + 0.2, bank, smoothstep(0.0, 1.0, (d - w) / 1.5))
	var h := bank + (d - w - 1.5) * floodplain_rise
	h += terrace_height * smoothstep(terrace_at - 4.0, terrace_at + 4.0, d)
	if d > terrace_at:
		h += (d - terrace_at) * hill_slope
	# Lumpy ground away from the water; the floodplain stays smooth.
	h += noise.get_noise_2d(x, z) * noise_amplitude * clampf((d - 6.0) / 20.0, 0.0, 1.0)
	return h


## Ground under a rectangle: the average height (where a foundation would
## sit) and how much the ground varies across it (min..max).
func ground_under(center: Vector3, w: float, d: float, rot_deg: float) -> Dictionary:
	var basis := Basis(Vector3.UP, deg_to_rad(rot_deg))
	var lo := INF
	var hi := -INF
	var total := 0.0
	var n := 0
	for ix in 3:
		for iz in 3:
			var p := center + basis * Vector3(-w / 2.0 + w * ix / 2.0, 0.0, -d / 2.0 + d * iz / 2.0)
			var h := height(p.x, p.z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
			total += h
			n += 1
	return {"mean": total / n, "min": lo, "max": hi, "range": hi - lo}
