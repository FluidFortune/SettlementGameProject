extends CanvasLayer
## The title screen (step 57). What the game opens on, and what Esc or the Game section's Menu brings back.
##
## Owner, 24 Dec 2026: "We should probably have an intro screen that gives you the game modes and load/save." And of the
## first one built, a box of buttons over a dimmed game: "the games we have for the GameLab have better intro screens
## ... There has to be something like that for Settlement." So this one is made the way those are: the whole screen,
## the game's own world behind it, the name of the game large over it, one line of what it is, a list of what to do
## with what each holds beside it, and the record along the bottom. In Settlement's own hand rather than an arcade's:
## an 1820s fat-face for the name (Abril Fatface by TypeTogether, SIL Open Font License,
## assets/fonts/OFL-AbrilFatface.txt), and the panels' gold and ink for everything else.
##
## It is a view and nothing more. The game waits behind it (hud.hold_for_title); the camera is borrowed for a slow turn
## about the homestead and given back where it was; and everything it does is something the simulation already offers
## (save_state, load_state, new_world, save_game). Nothing is listed that can't be played: New game lists the ways to
## play the simulation has (scripts/simulation/scenarios.gd, from data/rules/scenarios.json), and no others.

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Units = preload("res://scripts/ui/units.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Glyph = preload("res://scripts/ui/glyph.gd")
const CameraRig = preload("res://scripts/camera/camera_rig.gd")

## How to play, as its page says it. Kept to what a first hour needs; the rest is in the panels and the README.
const HOW := [
	"The family lives by itself. The Hales fetch water, find food, cut wood and mind their animals without being told, and keep in hand what you set them to keep.",
	"Yours to decide: what matters most (Priorities), what is built and where (Build), where the claim runs (Land), and what to answer when a neighbour asks.",
	"The panel at the right has the day and the speed, the stores in hand, and a tile for each thing to look into. Click a person, an animal or a building to see it.",
	"Mouse: the wheel zooms, the thumb wheel turns, right-drag orbits, press the wheel and drag to move across the land.",
	"Keys: W A S D or the arrows move, Q and E turn, R and F tilt. Space pauses, 1 to 4 set the speed, Tab folds the panel, Esc brings this screen.",
]
const NAME := "SETTLEMENT"
const TAGLINE := "One family.  One creek.  Everything after."
const MAKER := "A FluidFortune Game Labs project"
const DISPLAY_FONT := "res://assets/fonts/AbrilFatface-Regular.ttf"

const CREAM := Color("#f6eed9")
const DARK := Color("#0b1414")
const SHADE := Color("#a8741f")
const QUIET := Color("#d9d3c0")   # a line of explanation under the list
const FAINT := Color("#c9c4b0")   # the keys, the version

## The view behind the title: a long lens, looking down enough that the edge of the valley stays out of the picture,
## turning slowly about the homestead, which sits to the right of the words.
const VIEW := {"distance": 160.0, "pitch": -33.0, "fov": 44.0, "turn": 1.1, "aside": 0.2, "down": 0.07, "start_yaw": 70.0}
const ROW_W := 560.0    # a line of the list, in the sizes of a 1280 by 720 window (everything scales from that)
const GLIDE_IN := 0.9   # seconds from the player's view to the title's, when it is brought up from the game
const GLIDE_OUT := 0.7  # and back

signal opened
signal closed

var sim: Simulation
var hud                 # scripts/ui/hud.gd: its panels are put away while this is up
var rig: CameraRig
var home := Vector3.ZERO

var _open := false
var _closing := false
var _fresh := false
var _page := "main"
var _k := 1.0
var _root: Control
var _column: VBoxContainer
var _menu: VBoxContainer
var _note: Label
var _aside: PanelContainer     # the New game page: what the way on the gold line is, beside the list (step 59)
var _aside_line: Label
var _aside_text: Label
var _aside_goal: Label
var _aside_kept: Label
var _record: Label
var _keys: Label
var _veil: ColorRect
var _rows: Dictionary = {}     # id -> Button
var _first := ""               # the row that holds the keyboard when a page comes up
var _kept_shown := false       # the saved-games page: also the ones the game kept by itself
var _naming := false           # the saved-games page: a name is being typed
var _said := ""                # the saved-games page: what was just kept
var _name_edit: LineEdit
var _pose := {}                # the player's own view, to be given back
var _yaw := 0.0
var _blend := 0.0              # 0 the player's view, 1 the title's
var _fonts := {}
var _tween: Tween
var _rest := {}                # where the camera rests when a game is begun: the view the game starts with
var _recentre := false         # the game behind is being replaced by a new one: go in over its house


func _ready() -> void:
	layer = 20  # over the panels
	visible = false
	set_process(false)
	if rig != null:
		_rest = {"distance": rig.distance, "pitch": rig.pitch_deg, "yaw": rig.yaw_deg}
	get_viewport().size_changed.connect(func():
		if _open and not _closing:
			_settle_tween()
			_build())


## Whatever is fading is brought to its end at once (the window was resized under it; a tool wants the picture now).
func _settle_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _veil != null and is_instance_valid(_veil):
		_veil.color.a = 0.0


func is_open() -> bool:
	return _open


## How far the title's own view has come in: 0 the player's, 1 the title's (main.gd lights the valley by it).
func blend() -> float:
	return smoothstep(0.0, 1.0, _blend) if _open else 0.0


## Brings the title screen up. fresh: no game has been played yet, so there is nothing to continue and the thing to
## do is begin. instant: no glide of the camera (the game's own start; a tool's shot). from_black: the picture comes up
## out of black, as at the game's start.
func open(fresh := false, instant := false, from_black := false) -> void:
	if _open:
		return
	_open = true
	_closing = false
	_fresh = fresh
	_page = "main"
	_kept_shown = false
	_naming = false
	_said = ""
	if hud != null:
		hud.hold_for_title(true)
		hud.visible = false
	if rig != null:
		var cam: Camera3D = rig.camera()
		_pose = {"at": rig.position, "distance": rig.distance, "pitch": rig.pitch_deg, "yaw": rig.yaw_deg,
			"fov": cam.fov, "aside": cam.h_offset, "up": cam.v_offset, "follow": rig.follow_target}
		rig.follow_target = null
		rig.held = true
		_yaw = float(VIEW["start_yaw"]) if instant else rig.yaw_deg
	_blend = 1.0 if instant else 0.0
	visible = true
	_build()
	_veil.color.a = 1.0 if from_black else 0.0
	_column.modulate.a = 0.0
	_record.get_parent().modulate.a = 0.0
	if instant and not from_black:
		_column.modulate.a = 1.0
		_record.get_parent().modulate.a = 1.0
	else:
		_tween = create_tween().set_parallel(true)
		if from_black:
			_tween.tween_property(_veil, "color:a", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
		var wait := 0.45 if from_black else 0.15
		_tween.tween_property(_column, "modulate:a", 1.0, 0.5).set_delay(wait)
		_tween.tween_property(_record.get_parent(), "modulate:a", 1.0, 0.5).set_delay(wait + 0.2)
	set_process(true)
	_place_camera()
	opened.emit()


## Puts the title screen away and goes into the game: the camera glides back to where the player had it, and then
## the panels come back and the game goes on at the speed it had. instant: at once (a tool).
func close(instant := false) -> void:
	if not _open or _closing:
		return
	_closing = true
	var held := get_viewport().gui_get_focus_owner()
	if held != null and _root.is_ancestor_of(held):
		held.release_focus()
	_settle_tween()
	if instant or rig == null:
		_blend = 0.0
		_finish_close()
		return
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(_column, "modulate:a", 0.0, 0.2)
	_tween.tween_property(_record.get_parent(), "modulate:a", 0.0, 0.2)


func _finish_close() -> void:
	_open = false
	_closing = false
	set_process(false)
	visible = false
	if rig != null and not _pose.is_empty():
		var cam: Camera3D = rig.camera()
		cam.fov = float(_pose["fov"])
		cam.h_offset = float(_pose["aside"])
		cam.v_offset = float(_pose["up"])
		rig.place(_pose["at"], float(_pose["distance"]), float(_pose["pitch"]), fposmod(float(_pose["yaw"]), 360.0))
		if _pose["follow"] != null and is_instance_valid(_pose["follow"]):
			rig.follow_target = _pose["follow"]
		rig.held = false
	if hud != null:
		hud.visible = true
		hud.hold_for_title(false)
	closed.emit()


## The game behind the title is another one now (a saved game gone back to, a new game begun). The title turns about
## its house; and where the house is somewhere else, or the game is new, going in brings the camera to rest over that
## house as at a game's start, not over a place in the game that was.
func home_moved(at: Vector3) -> void:
	var far := Vector2(at.x - home.x, at.z - home.z).length() > 5.0
	home = at
	if not _open or _pose.is_empty():
		return
	if (far or _recentre) and not _rest.is_empty():
		_pose["at"] = at
		_pose["distance"] = float(_rest["distance"])
		_pose["pitch"] = float(_rest["pitch"])
		_pose["yaw"] = float(_rest["yaw"])
		_pose["follow"] = null
	_recentre = false


func _process(delta: float) -> void:
	if not _open:
		return
	_yaw = fposmod(_yaw + float(VIEW["turn"]) * delta, 360.0)
	if _closing:
		_blend = maxf(_blend - delta / GLIDE_OUT, 0.0)
		if _blend <= 0.0:
			_finish_close()
			return
	elif _blend < 1.0:
		_blend = minf(_blend + delta / GLIDE_IN, 1.0)
	_place_camera()


## The camera, somewhere between the player's own view (blend 0) and the title's slow turn (blend 1).
func _place_camera() -> void:
	if rig == null or _pose.is_empty():
		return
	var t := smoothstep(0.0, 1.0, _blend)
	var cam: Camera3D = rig.camera()
	var at_title := home
	if rig.ground.is_valid():
		at_title.y = float(rig.ground.call(home.x, home.z))
	var at: Vector3 = (_pose["at"] as Vector3).lerp(at_title, t)
	var dist := lerpf(float(_pose["distance"]), float(VIEW["distance"]), t)
	var pitch := lerpf(float(_pose["pitch"]), float(VIEW["pitch"]), t)
	var yaw := rad_to_deg(lerp_angle(deg_to_rad(float(_pose["yaw"])), deg_to_rad(_yaw), t))
	var fov := lerpf(float(_pose["fov"]), float(VIEW["fov"]), t)
	var view: Vector2 = get_viewport().get_visible_rect().size
	# The homestead right of the middle and a little below it, clear of the words: the picture is slid across by a
	# share of its width and down by a share of its height.
	var half := dist * tan(deg_to_rad(fov / 2.0))
	cam.fov = fov
	cam.h_offset = lerpf(float(_pose["aside"]), -2.0 * float(VIEW["aside"]) * half * (view.x / maxf(view.y, 1.0)), t)
	cam.v_offset = lerpf(float(_pose["up"]), 2.0 * float(VIEW["down"]) * half, t)
	rig.place(at, dist, pitch, yaw)


# --- What is on the screen -------------------------------------------------------------------------------------

func _font(file: String) -> Font:
	if file == "display":
		if not _fonts.has(file):
			var f: FontFile = null
			if ResourceLoader.exists(DISPLAY_FONT):
				f = load(DISPLAY_FONT) as FontFile
			if f == null and FileAccess.file_exists(DISPLAY_FONT):
				f = FontFile.new()
				if f.load_dynamic_font(DISPLAY_FONT) != OK:
					f = null
			if f != null:
				f.fallbacks = [ThemeDB.fallback_font]
			_fonts[file] = f if f != null else UiTheme.sans_bold()
		return _fonts[file]
	return UiTheme.font(file)


## A font with its letters set a little apart (capitals in a line want air).
func _spaced(file: String, apart: float) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = _font(file)
	fv.spacing_glyph = int(round(apart * _k))
	return fv


func _px(n: float) -> int:
	return int(round(n * _k))


func _text(text: String, font: Font, size: float, color: Color, outline := 0.0) -> Label:
	var l := Label.new()
	l.text = text
	var ls := LabelSettings.new()
	ls.font = font
	ls.font_size = _px(size)
	ls.font_color = color
	if outline > 0.0:
		ls.outline_size = _px(outline)
		ls.outline_color = Color(DARK, 0.9)
	l.label_settings = ls
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A wash of dark over part of the picture, so words can be read against a bright valley. (The panels are solid;
## this is the one place the game puts anything see-through on the screen, because it is the valley being shown.)
func _wash(from: Vector2, to: Vector2, stops: Array) -> TextureRect:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	for s in stops:
		offs.append(float(s[0]))
		cols.append(Color(DARK, float(s[1])))
	g.offsets = offs
	g.colors = cols
	var t := GradientTexture2D.new()
	t.gradient = g
	t.width = 256
	t.height = 256
	t.fill_from = from
	t.fill_to = to
	var r := TextureRect.new()
	r.texture = t
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_rows = {}
	var view: Vector2 = get_viewport().get_visible_rect().size
	_k = clampf(minf(view.x / 1280.0, view.y / 720.0), 0.7, 3.0)
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP  # nothing behind it is clicked through
	add_child(_root)
	_root.add_child(_wash(Vector2(0, 0), Vector2(1, 0), [[0.0, 0.9], [0.3, 0.78], [0.52, 0.3], [0.7, 0.0], [1.0, 0.0]]))
	_root.add_child(_wash(Vector2(0, 0), Vector2(0, 1), [[0.0, 0.5], [0.18, 0.0], [0.8, 0.0], [1.0, 0.78]]))

	_column = VBoxContainer.new()
	_column.position = Vector2(_px(72), _px(50))
	_column.add_theme_constant_override("separation", 0)
	_column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_column)

	var maker := HBoxContainer.new()
	maker.add_theme_constant_override("separation", _px(10))
	maker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	maker.add_child(Glyph.make("valley", UiTheme.GOLD, _px(20)))
	maker.add_child(_text(MAKER.to_upper(), _spaced("IBMPlexSansCondensed-SemiBold", 3.0), 14, UiTheme.GOLD, 3))
	_column.add_child(maker)
	_column.add_child(_gap(4))
	var mark := _wordmark()
	_column.add_child(mark)
	_column.add_child(_gap(6))
	_column.add_child(_rule(mark.custom_minimum_size.x))
	_column.add_child(_gap(12))
	_column.add_child(_text(TAGLINE.to_upper(), _spaced("IBMPlexSansCondensed-SemiBold", 2.5), 19, CREAM, 4))
	_column.add_child(_gap(30))
	_menu = VBoxContainer.new()
	_menu.add_theme_constant_override("separation", _px(6))
	_menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_column.add_child(_menu)
	_column.add_child(_gap(12))
	_note = _text("", _font("IBMPlexSans-Regular"), 14, QUIET, 3)
	_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_note.custom_minimum_size = Vector2(_px(ROW_W), 0)
	_note.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_column.add_child(_note)

	# Beside the list, on the New game page: what the way on the gold line is, and what it is to come through it.
	# (Under the list there is no room for it once there are more than three or four ways: step 59.)
	_aside = PanelContainer.new()
	var well := _bar(Color(DARK, 0.8), Color(UiTheme.GOLD, 0.32))
	well.content_margin_left = _px(22)
	well.content_margin_right = _px(20)
	well.content_margin_top = _px(14)
	well.content_margin_bottom = _px(16)
	_aside.add_theme_stylebox_override("panel", well)
	_aside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aside.visible = false
	var said := VBoxContainer.new()
	said.add_theme_constant_override("separation", _px(10))
	said.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aside_line = _text("", _spaced("IBMPlexSansCondensed-SemiBold", 2.5), 14, UiTheme.GOLD)
	said.add_child(_aside_line)
	_aside_text = _text("", _font("IBMPlexSans-Regular"), 15, CREAM)
	_aside_goal = _text("", _font("IBMPlexSans-Regular"), 15, CREAM)
	_aside_kept = _text("", _font("IBMPlexSans-Regular"), 13, QUIET)
	for l in [_aside_text, _aside_goal, _aside_kept]:
		l.label_settings.line_spacing = 2.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		said.add_child(l)
	_aside.add_child(said)
	_root.add_child(_aside)

	# Along the bottom: the valley's record at the left, as the other Game Labs titles show a season's; the keys at the right.
	var foot := Control.new()
	foot.set_anchors_preset(Control.PRESET_FULL_RECT)
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(foot)
	_record = _text("", _spaced("IBMPlexSansCondensed-SemiBold", 1.5), 15, CREAM, 3)
	_record.position = Vector2(_px(72), view.y - _px(52))
	foot.add_child(_record)
	var keys := _text("CLICK,  OR  ↑ ↓  AND  ENTER   ·   ESC  BACK", _spaced("IBMPlexSansCondensed-SemiBold", 1.5), 14, FAINT, 2)
	keys.position = Vector2(view.x - _px(72) - keys.get_minimum_size().x, view.y - _px(50))
	keys.set_meta("left", keys.position.x)
	foot.add_child(keys)
	_keys = keys
	var version := _text("VERSION %s" % str(ProjectSettings.get_setting("application/config/version", "")),
		_spaced("IBMPlexSansCondensed-SemiBold", 1.5), 14, FAINT, 2)
	version.position = Vector2(view.x - _px(72) - version.get_minimum_size().x, _px(50))
	foot.add_child(version)

	_veil = ColorRect.new()
	_veil.color = Color(0, 0, 0, 0)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_veil)
	_show_page(_page)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, _px(h))
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## The name of the game: fat-face capitals, cream, edged dark, with a gold shade thrown down and to the right, as a
## printer of the 1820s shaded the top line of a bill.
func _wordmark() -> Control:
	var size := 116.0
	var font := _spaced("display", 3.0)
	var dims: Vector2 = font.get_string_size(NAME, HORIZONTAL_ALIGNMENT_LEFT, -1, _px(size))
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.custom_minimum_size = Vector2(dims.x + _px(8), _px(size * 0.86))
	var lift := -_px(size * 0.265)  # a line keeps room above its capitals; the box doesn't
	for layer in [[Vector2(6, 7), SHADE, true], [Vector2(0, 0), CREAM, false]]:
		var l := _text(NAME, font, size, layer[1], 9)
		l.label_settings.outline_color = DARK
		if layer[2]:
			l.label_settings.shadow_color = Color(0, 0, 0, 0.5)
			l.label_settings.shadow_size = _px(10)
			l.label_settings.shadow_offset = Vector2(0, _px(7))
		l.position = Vector2(_px(layer[0].x) - _px(3), lift + _px(layer[0].y))
		box.add_child(l)
	return box


## A printer's rule under the name: thick over thin.
func _rule(width: float) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", maxi(_px(3), 2))
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part in [[3.0, 1.0], [1.0, 0.75]]:
		var r := ColorRect.new()
		r.color = Color(UiTheme.GOLD, float(part[1]))
		r.custom_minimum_size = Vector2(width, maxi(_px(float(part[0])), 1))
		r.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(r)
	return v


func _bar(bg: Color, edge: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = edge
	s.border_width_left = _px(4)
	s.set_corner_radius_all(2)
	s.anti_aliasing = true
	return s


## One line of the list: what it is, and beside it what it holds. The line that holds the keyboard (or has the
## mouse over it: the two are kept the same) is the gold one.
func _row(id: String, title: String, detail: String, action: Callable, plain := false) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_ALL
	b.custom_minimum_size = Vector2(_px(ROW_W), _px(48))
	b.clip_contents = true
	var quiet := _bar(Color(DARK, 0.74), Color(UiTheme.GOLD, 0.32))
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, quiet)
	b.add_theme_stylebox_override("pressed", _bar(UiTheme.GOLD.darkened(0.14), UiTheme.GOLD.darkened(0.14)))
	b.add_theme_stylebox_override("focus", _bar(UiTheme.GOLD, UiTheme.GOLD))
	var name_l := _text(title if plain else title.to_upper(),
		_font("IBMPlexSans-SemiBold") if plain else _spaced("IBMPlexSansCondensed-SemiBold", 1.5), 18 if plain else 24, CREAM)
	name_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	name_l.offset_left = _px(20)
	name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.add_child(name_l)
	var detail_l := _text(detail, _font("IBMPlexSans-Medium"), 13.5, Color(CREAM, 0.74))
	detail_l.set_anchors_preset(Control.PRESET_FULL_RECT)
	detail_l.offset_right = -_px(16)
	detail_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	detail_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	detail_l.offset_left = _px(34) + name_l.get_minimum_size().x  # what a line holds never runs under its name
	detail_l.clip_text = true
	detail_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.add_child(detail_l)
	b.set_meta("id", id)
	b.set_meta("name", name_l)
	b.set_meta("detail", detail_l)
	var lit := func(on: bool):
		name_l.label_settings.font_color = DARK if on else CREAM
		detail_l.label_settings.font_color = Color(DARK, 0.86) if on else Color(CREAM, 0.74)
	b.focus_entered.connect(func():
		lit.call(true)
		_row_took_focus(id))
	b.focus_exited.connect(func(): lit.call(false))
	b.mouse_entered.connect(func():
		if not _closing and not _naming:
			b.grab_focus())
	b.pressed.connect(func():
		if not _closing and action.is_valid():
			action.call())
	_rows[id] = b
	return b


## Gives a line of the list the keyboard ("" for the name being typed), if it is still there to take it: a page can
## be replaced in the same breath it was put up.
func _focus_row(id: String) -> void:
	if not _open or _closing:
		return
	if id == "":
		if _name_edit != null and is_instance_valid(_name_edit) and _name_edit.is_inside_tree():
			_name_edit.grab_focus()
	elif _rows.has(id):
		var b: Button = _rows[id]
		if is_instance_valid(b) and b.is_inside_tree():
			b.grab_focus()


func _heading(text: String) -> Label:
	return _text(text.to_upper(), _spaced("IBMPlexSansCondensed-SemiBold", 3.0), 15, UiTheme.GOLD, 3)


func _show_page(page: String) -> void:
	_page = page
	_rows = {}
	_name_edit = null
	for c in _menu.get_children():
		_menu.remove_child(c)
		c.queue_free()
	_note.text = ""
	_aside.visible = false
	match page:
		"new":
			_page_new()
		"saves":
			_page_saves()
		"how":
			_page_how()
		_:
			_page_main()
	_set_record()
	_focus_row.call_deferred(_first)


func _page_main() -> void:
	var living: int = sim.household.living().size()
	var us: String = sim.household.plural()
	if _fresh:
		_menu.add_child(_row("continue", "Begin", "%s · the %s' first morning in the valley" % [sim.clock.date_text(), us], func(): close()))
	else:
		var way_name: String = sim.Scenarios.label(sim)  # "" for the plain valley: a way with a goal is named
		_menu.add_child(_row("continue", "Continue", "%s%s · the %s, %s" % [(way_name + " · ") if way_name != "" else "", sim.clock.date_text(), us,
			("%d at home" % living) if living > 0 else "the homestead silent"], func(): close()))
		var ways: Array = sim.Scenarios.ways(sim)
		_menu.add_child(_row("new", "New game", str(ways[0]["title"]) if ways.size() == 1 else "%d ways to play" % ways.size(),
			func(): _show_page("new")))
	var counts := _save_counts()
	if not _fresh or counts[0] + counts[1] > 0:
		var held := "none yet: the game saves itself each dawn"
		if counts[0] + counts[1] > 0:
			held = "%s by name · %d the game has kept" % ["none" if counts[0] == 0 else str(counts[0]), counts[1]]
		_menu.add_child(_row("saves", "Saved games", held, func(): _show_page("saves")))
	_menu.add_child(_row("how", "How to play", "", func(): _show_page("how")))
	_menu.add_child(_units_row())
	_menu.add_child(_row("quit", "Quit", "the game is saved first", func():
		sim.save_game(true)
		get_tree().quit()))
	_first = "continue"


func _units_row() -> Button:
	var words := {"us": "°F · lb · gal · yd", "metric": "°C · kg · L · m"}
	var b := _row("units", "Units", "‹  %s  ›" % str(words.get(Units.system, "")), Callable())
	var flip := func():
		Units.set_system("metric" if Units.system == "us" else "us")
		(b.get_meta("detail") as Label).text = "‹  %s  ›" % str(words.get(Units.system, ""))
		if hud != null:
			hud.units_set()
	b.pressed.connect(flip)
	b.gui_input.connect(func(ev: InputEvent):
		if ev.is_action_pressed("ui_left") or ev.is_action_pressed("ui_right"):
			flip.call()
			b.accept_event())
	return b


## A new game: the ways to play, each with what it is. Choosing one begins it; the game being played is kept first.
## The first is the valley from 1824, which has no goal and no end; the others each have a morning they are looked at.
func _page_new() -> void:
	_menu.add_child(_heading("A new game"))
	var i := 0
	for way in sim.Scenarios.ways(sim):
		var id := str(way["id"])
		_menu.add_child(_row("way:%d" % i, str(way["title"]), str(way.get("line", "")), func(): _begin(id)))
		i += 1
	_menu.add_child(_row("back", "Back", "", func(): _show_page("main")))
	_first = "way:0"


## How to play: a page to read, and Back.
func _page_how() -> void:
	_menu.add_child(_heading("How to play"))
	var well := PanelContainer.new()
	var box := _bar(Color(DARK, 0.8), Color(UiTheme.GOLD, 0.32))
	box.content_margin_left = _px(20)
	box.content_margin_right = _px(18)
	box.content_margin_top = _px(11)
	box.content_margin_bottom = _px(12)
	well.add_theme_stylebox_override("panel", box)
	well.custom_minimum_size = Vector2(_px(ROW_W), 0)
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := VBoxContainer.new()
	lines.add_theme_constant_override("separation", _px(6))
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for para in HOW:
		var l := _text(str(para), _font("IBMPlexSans-Regular"), 14, CREAM)
		l.label_settings.line_spacing = 1.0
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(_px(ROW_W - 40), 0)
		lines.add_child(l)
	well.add_child(lines)
	_menu.add_child(well)
	_menu.add_child(_row("back", "Back", "", func(): _show_page("main")))
	_first = "back"


func _begin(way_id: String) -> void:
	# The game that was being played is kept first, among the saves.
	_recentre = true
	if hud != null:
		hud.start_new_world(way_id)
	else:
		sim.save_state("Before a new world", "before")
		sim.new_world(way_id)
		sim.save_game(true)
	_fresh = false
	close()


## The saved games: keep this moment under a name, or go back to one. Named ones first; the ones the game kept by
## itself (the 1st of each month, the moment before each load) behind a line that shows them.
func _page_saves() -> void:
	_menu.add_child(_heading("Saved games"))
	var named: Array = []
	var kept: Array = []
	for e in sim.list_states():
		if str(e.get("kind", "named")) == "named":
			named.append(e)
		else:
			kept.append(e)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", _px(6))
	list.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lines := 0
	_first = "back"
	if not _fresh:
		if _naming:
			_name_edit = LineEdit.new()
			_name_edit.placeholder_text = "A name for this moment, then Enter  (Esc: never mind)"
			_name_edit.custom_minimum_size = Vector2(_px(ROW_W), _px(48))
			_name_edit.add_theme_font_override("font", _font("IBMPlexSans-Medium"))
			_name_edit.add_theme_font_size_override("font_size", _px(17))
			_name_edit.add_theme_color_override("font_color", CREAM)
			_name_edit.add_theme_color_override("font_placeholder_color", Color(CREAM, 0.5))
			_name_edit.add_theme_color_override("caret_color", UiTheme.GOLD)
			var well := _bar(Color(DARK, 0.92), UiTheme.GOLD)
			well.set_border_width_all(maxi(_px(1), 1))
			well.border_width_left = _px(4)
			well.content_margin_left = _px(20)
			well.content_margin_right = _px(12)
			for state in ["normal", "focus"]:
				_name_edit.add_theme_stylebox_override(state, well)
			_name_edit.text_submitted.connect(_keep_as)
			list.add_child(_name_edit)
			_focus_row.call_deferred("")
			_first = ""
		else:
			list.add_child(_row("keep", "Keep this moment", "under a name · %s" % sim.clock.date_text(), func():
				_naming = true
				_show_page("saves")))
			_first = "keep"
		lines += 1
	for e in named:
		list.add_child(_save_row(e))
		lines += 1
	if not kept.is_empty():
		list.add_child(_row("kept", "The %d the game kept" % kept.size(), "hide" if _kept_shown else "show", func():
			_kept_shown = not _kept_shown
			_show_page("saves")
			_focus_row.call_deferred("kept")))
		lines += 1
		if _kept_shown:
			for e in kept:
				list.add_child(_save_row(e))
				lines += 1
	var shown := mini(lines, 5)
	var scroll := ScrollContainer.new()
	scroll.theme = UiTheme.make()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(_px(ROW_W) + (_px(16) if lines > shown else 0), shown * _px(48) + maxi(shown - 1, 0) * _px(6))
	scroll.add_child(list)
	_menu.add_child(scroll)
	_menu.add_child(_row("back", "Back", "", func():
		_naming = false
		_said = ""
		_show_page("main")))
	if _said != "":
		_note.text = _said
	elif named.is_empty() and kept.is_empty():
		_note.text = "Nothing kept yet. The game saves itself each dawn, and keeps the 1st of each month."
	else:
		_note.text = "Going back to one makes it the game you are playing; the one you were playing is kept first."


func _save_row(e: Dictionary) -> Button:
	var fname := str(e.get("file", ""))
	var kind := str(e.get("kind", "named"))
	var when := "%s, %s" % [str(e.get("date", "")), str(e.get("time", ""))]
	if kind == "monthly":
		when += " · kept on the 1st"
	elif kind == "before":
		when += " · kept before a load"
	return _row("save:" + fname, str(e.get("label", fname)), when, func(): _load(fname), true)


func _load(fname: String) -> void:
	if sim.load_state(fname):
		_fresh = false
		close()
	else:
		_said = "That one couldn't be loaded."
		_show_page("saves")


func _keep_as(text: String) -> void:
	var f: String = sim.save_state(text)
	_naming = false
	_said = ("Kept: %s, %s." % [sim.clock.date_text(), sim.clock.time_text()]) if f != "" else "That couldn't be saved."
	_show_page("saves")


## [saved by name, kept by the game]
func _save_counts() -> Array:
	var named := 0
	var kept := 0
	for e in sim.list_states():
		if str(e.get("kind", "named")) == "named":
			named += 1
		else:
			kept += 1
	return [named, kept]


## The record along the bottom: what the valley has become so far, in a line (the page it comes from is the
## panels' "The valley so far"). The keys give way to it where a narrow window hasn't room for both.
func _set_record() -> void:
	var t: String = sim.Traits.summary(sim)
	_record.text = ("The valley so far   ·   %s" % t.replace(" · ", "   ·   ")).to_upper() if t != "" else ""
	_keys.visible = _record.position.x + _record.get_minimum_size().x + _px(40) < float(_keys.get_meta("left"))


## What is being said about the row that holds the keyboard: beside the list (the New game page) or under it.
func said() -> String:
	if _aside != null and _aside.visible:
		return " ".join(PackedStringArray([_aside_text.text, _aside_goal.text, _aside_kept.text])).strip_edges()
	return str(_note.text)


## Is it said beside the list (true) or under it?
func said_beside() -> bool:
	return _aside != null and _aside.visible


## A line about the row that holds the keyboard, where there is something worth saying: beside the list for a way to
## play, which has a paragraph to itself; under the list for anything shorter.
func _row_took_focus(id: String) -> void:
	if _page == "new":
		_aside.visible = false
		_note.text = ""
		if id.begins_with("way:"):
			var way: Dictionary = (sim.Scenarios.ways(sim) as Array)[int(id.substr(4))]
			var kept := "" if _fresh else "The game you are playing is kept first, among the saved ones."
			var view: Vector2 = get_viewport().get_visible_rect().size
			var left := float(_px(72.0 + ROW_W + 28.0))
			var wide := view.x - left - float(_px(72))
			if wide >= float(_px(300)) and _rows.has("way:0"):
				# Beside the list, its top level with the first line's.
				_aside_line.text = str(way.get("line", "")).to_upper()
				_aside_text.text = Units.render(str(way.get("text", "")))
				_aside_goal.text = Units.render(str(way.get("goal_text", "")))
				_aside_goal.visible = _aside_goal.text != ""
				_aside_kept.text = kept
				_aside_kept.visible = kept != ""
				# (A wrapped line knows its height only once it has its width: given here, and the well is drawn in to
				# what it holds now and again once the lines have been laid out.)
				var line_w := minf(wide, float(_px(548))) - float(_px(42))
				for l in [_aside_text, _aside_goal, _aside_kept]:
					l.custom_minimum_size = Vector2(line_w, 0)
					l.size = Vector2(line_w, 0)
				_aside.position = Vector2(left, (_rows["way:0"] as Button).global_position.y)
				_aside.visible = true
				_aside.reset_size()
				_aside.reset_size.call_deferred()
			else:
				# (a window too narrow to have anything beside the list: under it, as before)
				var said := str(way.get("text", ""))
				if str(way.get("goal_text", "")) != "":
					said += " " + str(way["goal_text"])
				_note.text = Units.render(said) + ("" if kept == "" else " " + kept)
	elif _page == "main":
		_note.text = ""


# --- Keys ------------------------------------------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE and not _closing:
			back()
		get_viewport().set_input_as_handled()  # no key is the game's while this is up


## Esc: out of what is being typed, else back a page, else into the game.
func back() -> void:
	if _naming:
		_naming = false
		_show_page("saves")
	elif _page != "main":
		_said = ""
		_show_page("main")
	else:
		close()


## Presses a line of the list as a click would (the tools use it).
func press(id: String) -> bool:
	if not _rows.has(id):
		return false
	(_rows[id] as Button).pressed.emit()
	return true


func rows() -> Array:
	return _rows.keys()


func page() -> String:
	return _page


func title_of(id: String) -> String:
	return str(((_rows[id] as Button).get_meta("name") as Label).text) if _rows.has(id) else ""


func detail(id: String) -> String:
	return str(((_rows[id] as Button).get_meta("detail") as Label).text) if _rows.has(id) else ""
