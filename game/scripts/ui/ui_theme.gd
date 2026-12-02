## The look of the panels (step 44): solid, dark, ruled, like the owner's Clinician workbench, made for the game.
## Every panel, card and window takes its colours, fonts and button shapes from make(); nothing on screen is
## see-through. Fonts: IBM Plex Sans, Sans Condensed and Mono (SIL Open Font License, assets/fonts/OFL.txt).
extends RefCounted

# Ground and rules
const PANEL := Color("#111a1c")       # the panel itself
const RAISED := Color("#182426")      # masthead, tiles, buttons
const SUNK := Color("#0c1315")        # wells inside a pane: a family's card, a project
const HOVER := Color("#213235")
const SELECT := Color("#22383a")
const RULE := Color("#2c3d40")
const RULE2 := Color("#1f2d30")
# Ink
const INK := Color("#e8eeeb")
const INK2 := Color("#aebdb8")
const INK3 := Color("#7b8d88")
# Accents (The Clinician's, put to the game's uses)
const GOLD := Color("#ffd166")        # titles, the open section, what's selected
const CYAN := Color("#4dd9ff")        # water
const GREEN := Color("#5fe3a1")       # well, stocked, done
const RED := Color("#ff5f7a")         # empty, ill, failing
const AMBER := Color("#ffae42")       # running low
const WHEAT := Color("#e9c46a")       # food
const WOOD := Color("#e08a5a")        # firewood
const HAY := Color("#c9b458")         # hay
const STONE := Color("#a9b4b8")       # stone
const SALT := Color("#d9dee0")        # salt

const RESOURCE_COLORS := {"water": CYAN, "food": WHEAT, "firewood": WOOD, "hay": HAY, "stone": STONE, "salt": SALT}

const FONT_DIR := "res://assets/fonts/"
static var _fonts: Dictionary = {}
static var _theme: Theme


## A font by file name (IBMPlexSans-Regular and so on). Loaded from the imported resource when the editor has
## imported it, else straight from the file (headless runs and the screenshot tool don't import).
static func font(name: String) -> Font:
	if _fonts.has(name):
		return _fonts[name]
	var path := FONT_DIR + name + ".woff2"
	var f: FontFile = null
	if ResourceLoader.exists(path):
		f = load(path) as FontFile
	if f == null and FileAccess.file_exists(path):
		f = FontFile.new()
		if f.load_dynamic_font(path) != OK:
			f = null
	var out: Font = ThemeDB.fallback_font
	if f != null:
		# Plex has no ✝ or ▸: those come from Godot's own font.
		f.fallbacks = [ThemeDB.fallback_font]
		f.hinting = TextServer.HINTING_LIGHT
		f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		out = f
	_fonts[name] = out
	return out


static func sans() -> Font:
	return font("IBMPlexSans-Regular")


static func sans_medium() -> Font:
	return font("IBMPlexSans-Medium")


static func sans_bold() -> Font:
	return font("IBMPlexSans-SemiBold")


static func mono() -> Font:
	return font("IBMPlexMono-Regular")


static func mono_medium() -> Font:
	return font("IBMPlexMono-Medium")


static func cond() -> Font:
	return font("IBMPlexSansCondensed-SemiBold")


static func box(bg: Color, border := Color(0, 0, 0, 0), width := 0, radius := 3, pad := Vector4(8, 5, 8, 5)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	s.anti_aliasing = true
	return s


## A box with a coloured edge on one side only (the open tile's gold underline, a pane's gold rule).
static func edged(bg: Color, edge: Color, side: String, width := 2, radius := 3, pad := Vector4(8, 5, 8, 5)) -> StyleBoxFlat:
	var s := box(bg, edge, 0, radius, pad)
	match side:
		"bottom":
			s.border_width_bottom = width
		"left":
			s.border_width_left = width
		"top":
			s.border_width_top = width
	return s


static func make() -> Theme:
	if _theme != null:
		return _theme
	var t := Theme.new()
	t.default_font = sans()
	t.default_font_size = 13

	# Labels
	t.set_color("font_color", "Label", INK)
	t.set_color("font_shadow_color", "Label", Color(0, 0, 0, 0))
	t.set_constant("line_spacing", "Label", 1)
	_label(t, "Caps", cond(), 11, INK3)          # small capitals over a block: STORES, SKILLS
	_label(t, "Title", cond(), 17, GOLD)         # a pane's title
	_label(t, "Name", sans_bold(), 14, INK)      # a person's or a family's name
	_label(t, "Muted", sans(), 12, INK2)         # details under a line
	_label(t, "Faint", sans(), 11, INK3)         # notes, dates
	_label(t, "Mono", mono(), 12, INK2)          # figures
	_label(t, "Value", mono_medium(), 16, INK)   # a gauge's figure
	_label(t, "Clock", mono_medium(), 22, INK)   # the time of day
	_label(t, "Date", sans_bold(), 15, INK)      # the date

	# Buttons: solid, ruled, square-cornered
	t.set_font("font", "Button", sans_medium())
	t.set_font_size("font_size", "Button", 13)
	t.set_stylebox("normal", "Button", box(RAISED, RULE, 1))
	t.set_stylebox("hover", "Button", box(HOVER, Color("#3a5155"), 1))
	t.set_stylebox("pressed", "Button", box(SELECT, GOLD, 1))
	t.set_stylebox("hover_pressed", "Button", box(SELECT, GOLD, 1))
	t.set_stylebox("disabled", "Button", box(Color("#141e20"), RULE2, 1))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", GOLD)
	t.set_color("font_hover_pressed_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color("#56655f"))
	t.set_color("icon_normal_color", "Button", INK2)
	t.set_color("icon_pressed_color", "Button", GOLD)

	# A row in a list (a person, an animal): flat until the mouse is on it
	t.set_type_variation("Row", "Button")
	t.set_stylebox("normal", "Row", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_stylebox("hover", "Row", box(HOVER, Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_stylebox("pressed", "Row", box(SELECT, Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_stylebox("hover_pressed", "Row", box(SELECT, Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_font("font", "Row", sans())

	# A section tile: raised, and gold underneath when its section is open
	t.set_type_variation("Tile", "Button")
	t.set_stylebox("normal", "Tile", box(RAISED, RULE, 1, 3, Vector4(0, 0, 0, 0)))
	t.set_stylebox("hover", "Tile", box(HOVER, Color("#3a5155"), 1, 3, Vector4(0, 0, 0, 0)))
	var on := box(SELECT, RULE, 1, 3, Vector4(0, 0, 0, 0))
	on.border_color = GOLD
	on.border_width_bottom = 3
	t.set_stylebox("pressed", "Tile", on)
	t.set_stylebox("hover_pressed", "Tile", on)

	# The speed buttons: one segmented strip; the speed you're on is filled gold
	t.set_type_variation("Seg", "Button")
	t.set_stylebox("normal", "Seg", box(RAISED, RULE, 1, 2, Vector4(4, 4, 4, 4)))
	t.set_stylebox("hover", "Seg", box(HOVER, Color("#3a5155"), 1, 2, Vector4(4, 4, 4, 4)))
	t.set_stylebox("pressed", "Seg", box(GOLD, GOLD, 1, 2, Vector4(4, 4, 4, 4)))
	t.set_stylebox("hover_pressed", "Seg", box(GOLD.lightened(0.15), GOLD, 1, 2, Vector4(4, 4, 4, 4)))
	t.set_font("font", "Seg", cond())
	t.set_font_size("font_size", "Seg", 12)
	t.set_color("font_pressed_color", "Seg", PANEL)
	t.set_color("font_hover_pressed_color", "Seg", PANEL)

	# Quiet buttons (Hide, close, ▲ ▼): no box until the mouse is on them
	t.set_type_variation("Quiet", "Button")
	t.set_stylebox("normal", "Quiet", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_stylebox("hover", "Quiet", box(HOVER, Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_stylebox("pressed", "Quiet", box(SELECT, Color(0, 0, 0, 0), 0, 3, Vector4(6, 3, 6, 3)))
	t.set_font("font", "Quiet", cond())
	t.set_font_size("font_size", "Quiet", 12)
	t.set_color("font_color", "Quiet", INK2)

	# Check boxes: a ruled square, filled gold when ticked
	t.set_font("font", "CheckBox", sans())
	t.set_font_size("font_size", "CheckBox", 13)
	t.set_color("font_color", "CheckBox", INK)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", INK)
	t.set_color("font_hover_pressed_color", "CheckBox", Color.WHITE)
	t.set_color("font_focus_color", "CheckBox", INK)
	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckBox", box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Vector4(2, 2, 4, 2)))
	t.set_stylebox("hover", "CheckBox", box(HOVER, Color(0, 0, 0, 0), 0, 3, Vector4(2, 2, 4, 2)))
	t.set_icon("unchecked", "CheckBox", _check_icon(false))
	t.set_icon("checked", "CheckBox", _check_icon(true))
	t.set_icon("radio_unchecked", "CheckBox", _check_icon(false))
	t.set_icon("radio_checked", "CheckBox", _check_icon(true))
	t.set_constant("h_separation", "CheckBox", 7)

	# Bars: a dark trough; each bar sets its own fill colour (bar_fill())
	t.set_stylebox("background", "ProgressBar", box(Color("#0b1113"), RULE2, 1, 2, Vector4(0, 0, 0, 0)))
	t.set_stylebox("fill", "ProgressBar", box(GOLD, Color(0, 0, 0, 0), 0, 2, Vector4(0, 0, 0, 0)))

	# Panels
	t.set_stylebox("panel", "PanelContainer", box(PANEL, RULE, 1, 4, Vector4(0, 0, 0, 0)))
	t.set_type_variation("Masthead", "PanelContainer")
	var mh := box(RAISED, RULE, 0, 0, Vector4(12, 9, 12, 9))
	mh.border_width_bottom = 1
	mh.corner_radius_top_left = 4
	mh.corner_radius_top_right = 4
	t.set_stylebox("panel", "Masthead", mh)
	t.set_type_variation("Strip", "PanelContainer")
	var strip := box(PANEL, RULE2, 0, 0, Vector4(10, 8, 10, 8))
	strip.border_width_bottom = 1
	t.set_stylebox("panel", "Strip", strip)
	t.set_type_variation("Pane", "PanelContainer")
	var pane := box(PANEL, RULE, 0, 0, Vector4(12, 8, 8, 10))
	pane.border_width_top = 1
	t.set_stylebox("panel", "Pane", pane)
	t.set_type_variation("SubCard", "PanelContainer")
	t.set_stylebox("panel", "SubCard", box(SUNK, RULE2, 1, 3, Vector4(8, 6, 8, 7)))
	t.set_type_variation("Dialog", "PanelContainer")
	t.set_stylebox("panel", "Dialog", box(PANEL, Color("#3a5155"), 1, 5, Vector4(14, 12, 14, 12)))

	# Scrolling: a slim bar that's there when it's needed
	var trough := box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 3, Vector4(0, 0, 0, 0))
	t.set_stylebox("scroll", "VScrollBar", trough)
	t.set_stylebox("scroll_focus", "VScrollBar", trough)
	t.set_stylebox("grabber", "VScrollBar", box(Color("#2f4245"), Color(0, 0, 0, 0), 0, 3, Vector4(4, 4, 4, 4)))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(Color("#456064"), Color(0, 0, 0, 0), 0, 3, Vector4(4, 4, 4, 4)))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(GOLD.darkened(0.3), Color(0, 0, 0, 0), 0, 3, Vector4(4, 4, 4, 4)))
	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())

	# The journal
	t.set_font("normal_font", "RichTextLabel", sans())
	t.set_font_size("normal_font_size", "RichTextLabel", 12)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_constant("line_separation", "RichTextLabel", 4)

	# Rules between blocks
	var sep := StyleBoxLine.new()
	sep.color = RULE2
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 9)

	# Text boxes, drop-downs, menus, tooltips
	t.set_stylebox("normal", "LineEdit", box(SUNK, RULE, 1, 3, Vector4(8, 5, 8, 5)))
	t.set_stylebox("focus", "LineEdit", box(SUNK, GOLD.darkened(0.2), 1, 3, Vector4(8, 5, 8, 5)))
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("caret_color", "LineEdit", GOLD)
	t.set_color("font_placeholder_color", "LineEdit", INK3)
	t.set_stylebox("normal", "OptionButton", box(RAISED, RULE, 1))
	t.set_stylebox("hover", "OptionButton", box(HOVER, Color("#3a5155"), 1))
	t.set_stylebox("pressed", "OptionButton", box(SELECT, GOLD, 1))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())
	t.set_color("font_color", "OptionButton", INK)
	t.set_stylebox("panel", "PopupMenu", box(PANEL, Color("#3a5155"), 1, 4, Vector4(4, 4, 4, 4)))
	t.set_stylebox("hover", "PopupMenu", box(SELECT, Color(0, 0, 0, 0), 0, 3, Vector4(4, 2, 4, 2)))
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", GOLD)
	t.set_stylebox("panel", "TooltipPanel", box(Color("#0b1113"), Color("#3a5155"), 1, 4, Vector4(9, 6, 9, 6)))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font("font", "TooltipLabel", sans())
	t.set_font_size("font_size", "TooltipLabel", 13)
	_theme = t
	return t


static func _label(t: Theme, name: String, f: Font, size: int, color: Color) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, f)
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)


## A 16-pixel check box: a ruled square, and a gold square inside when ticked.
static func _check_icon(on: bool) -> Texture2D:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var edge := Color("#5c7378")
	for i in range(1, n - 1):
		img.set_pixel(i, 1, edge)
		img.set_pixel(i, n - 2, edge)
		img.set_pixel(1, i, edge)
		img.set_pixel(n - 2, i, edge)
	if on:
		img.fill_rect(Rect2i(4, 4, n - 8, n - 8), GOLD)
	return ImageTexture.create_from_image(img)


## A bar's fill in a given colour (each resource has its own).
static func bar_fill(bar: ProgressBar, color: Color) -> void:
	bar.add_theme_stylebox_override("fill", box(color, Color(0, 0, 0, 0), 0, 2, Vector4(0, 0, 0, 0)))


## How a store stands, as a colour: red when there's under a day, amber under half of what the household aims
## to keep, else the resource's own colour.
static func level_color(resource: String, days: float, target_days: float) -> Color:
	if days < 1.0:
		return RED
	if target_days > 0.0 and days < 0.5 * target_days:
		return AMBER
	return RESOURCE_COLORS.get(resource, INK)
