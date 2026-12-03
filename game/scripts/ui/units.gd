extends RefCounted
## Display units. The simulation works in metric throughout; this turns
## quantities into US customary (°F, lb, gal, yd, ft, in) or metric for
## display, by the player's preference, which is remembered between games.
##
## Text from the simulation (journal lines, building histories, structure
## descriptions) carries quantities as tokens like [[kg:60]] or [[C:-4]], so
## switching units re-renders old entries too. Units:
##   kg  mass            L  volume          C  temperature
##   m   distance (yd)   ft building size (m shown as ft)
##   m2  area            cm snow depth      mm rain or snow fall
##   land  land area in m² (shown as acres or hectares)

const SETTINGS_PATH := "user://settings.cfg"

static var system := "us"  # "us" or "metric"
static var _loaded := false
static var _regex: RegEx


static func load_preference() -> void:
	if _loaded:
		return
	_loaded = true
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) == OK:
		system = str(cfg.get_value("display", "units", "us"))


static func set_system(s: String) -> void:
	system = "metric" if s == "metric" else "us"
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS_PATH)
	cfg.set_value("display", "units", system)
	cfg.save(SETTINGS_PATH)


static func is_metric() -> bool:
	return system == "metric"


## A tidy number: 1.5, 12, 1,320.
static func num(x: float) -> String:
	var r := roundi(x)
	if absf(x) >= 10.0 or is_equal_approx(x, float(r)):
		var digits := str(absi(r))
		var out := ""
		while digits.length() > 3:
			out = "," + digits.substr(digits.length() - 3) + out
			digits = digits.substr(0, digits.length() - 3)
		return ("-" if r < 0 else "") + digits + out
	return "%.1f" % x


## The value converted to the display system (metric input).
static func to_display(unit: String, value: float) -> float:
	if unit == "land":
		return value / (10000.0 if is_metric() else 4046.86)
	if is_metric():
		return value
	match unit:
		"kg":
			return value * 2.20462
		"L":
			return value * 0.264172
		"C":
			return value * 9.0 / 5.0 + 32.0
		"m":
			return value * 1.09361
		"ft":
			return value * 3.28084
		"m2":
			return value * 10.7639
		"cm":
			return value / 2.54
		"mm":
			return value / 25.4
		"kmh":
			return value * 0.621371
	return value


## The unit's name in the display system.
static func label(unit: String) -> String:
	var metric := {"kg": "kg", "L": "L", "C": "°C", "m": "m", "ft": "m", "m2": "m²", "cm": "cm", "mm": "mm", "land": "ha", "kmh": "km/h"}
	var us := {"kg": "lb", "L": "gal", "C": "°F", "m": "yd", "ft": "ft", "m2": "sq ft", "cm": "in", "mm": "in", "land": "acres", "kmh": "mph"}
	return str((metric if is_metric() else us).get(unit, unit))


## e.g. q("kg", 60) -> "132 lb" or "60 kg"; q("C", -4) -> "25°F".
static func q(unit: String, value: float) -> String:
	var v := to_display(unit, value)
	if unit == "C":
		return "%d%s" % [roundi(v), label(unit)]
	if unit == "mm" and not is_metric():
		return "%.1f in" % v
	if unit == "land" or unit == "kmh":
		return "%.1f %s" % [v, label(unit)]
	return "%s %s" % [num(v), label(unit)]


## A token the simulation writes into text, rendered later by render().
static func token(unit: String, value: float) -> String:
	return "[[%s:%s]]" % [unit, str(snappedf(value, 0.01))]


static func render(text: String) -> String:
	if not text.contains("[["):
		return text
	if _regex == null:
		_regex = RegEx.new()
		_regex.compile("\\[\\[(\\w+):(-?[0-9.]+)\\]\\]")
	var out := ""
	var last := 0
	for m in _regex.search_all(text):
		out += text.substr(last, m.get_start() - last)
		out += q(m.get_string(1), m.get_string(2).to_float())
		last = m.get_end()
	return out + text.substr(last)
