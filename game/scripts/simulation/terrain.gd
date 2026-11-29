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


## Creek centre line (region x) at a given region z.
func creek_x(z: float) -> float:
	return anchor.x + creek_base_x + creek_amplitude * sin((z - anchor.z) / creek_wavelength)


## Height of the creek bed at a given z.
func bed(z: float) -> float:
	return bed_at_middle - bed_slope * (z - bed_reference_z)


## Height of the bank tops at a given z: above this, the creek floods.
func bank_top(z: float) -> float:
	return bed(z) + bank_height


## Horizontal distance from the creek's centre line.
func distance_to_creek(x: float, z: float) -> float:
	var slope := creek_amplitude / creek_wavelength * cos((z - anchor.z) / creek_wavelength)
	return absf(x - creek_x(z)) / sqrt(1.0 + slope * slope)


func height(x: float, z: float) -> float:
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
