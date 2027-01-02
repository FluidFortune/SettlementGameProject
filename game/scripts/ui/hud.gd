extends CanvasLayer
## On-screen panel: date and speed, household, stores, work, journal and
## save/load, plus a person card (click someone in the world or in the list).
## Reads everything from the simulation; holds no game state of its own.

signal follow_requested(person_id: String)
signal build_requested(structure_type: String)
signal units_changed
signal claim_edit_requested
signal way_requested(kind_id: String)
signal plot_command(what: String)
signal bounds_toggled(on: bool)
signal land_preview(corners: Array)
signal menu_requested  ## the Game section's Menu button: main.gd brings the title screen
signal country_toggled(on: bool)  ## the Game section's box: draw the land round the valley, or not (step 61)
signal measure_requested  ## and its button: what that land costs to draw, measured from where the view is

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const Units = preload("res://scripts/ui/units.gd")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")
const Glyph = preload("res://scripts/ui/glyph.gd")
const Traits = preload("res://scripts/simulation/traits.gd")
const CountryMap = preload("res://scripts/ui/country_map.gd")
const PANEL_WIDTH := 372.0
## The panel's sections, in the order of their tiles: [title (its name in settings and for the screenshot
## tool), the tile's word, its icon]. Only one is open at a time (step 44).
const SECTIONS := [
	["Household", "Household", "house"],
	["Neighbors", "Neighbors", "neighbors"],
	["Animals", "Animals", "animals"],
	["Land", "Land", "land"],
	["Water", "Water", "water"],
	["Stores", "Stores", "stores"],
	["Household priorities", "Priorities", "priorities"],
	["Work", "Work", "work"],
	["Build", "Build", "build"],
	["Projects", "Projects", "projects"],
	["Journal", "Journal", "journal"],
	["Game", "Game", "game"],
]
## The valley so far (step 54): a tile of its own across the top of the grid, which opens a page (not a section of
## the pane: it's a long read, and the game waits while it's open). What the valley's record adds up to.
const VALLEY := ["The valley so far", "The valley so far", "valley"]
const GAUGES := ["water", "food", "firewood", "hay"]
const GAUGE_NAMES := {"water": "Water", "food": "Food", "firewood": "Wood", "hay": "Hay"}
const RESOURCE_GLYPHS := {"water": "water", "food": "wheat", "firewood": "flame", "hay": "hay", "stone": "dot", "salt": "dot"}
const JOURNAL_SHOWN := 40
const CONTROLS_TEXT := "Scroll wheel: zoom · thumb wheel: rotate · right-drag: orbit · wheel-click drag: pan · WASD or arrows: move · Q / E rotate · R / F tilt\nClick a person, animal or building to see them · Space: pause · 1 slow · 2 normal · 3 fast · 4 fastest · Tab: fold the panel · Esc: the title screen (continue, a new game, the saved ones)"
const LOG_SHOWN := 7
const SPEED_LABELS := ["⏸", "Slow", "▶", "▶▶", "▶▶▶"]
const CONDITION_TEXT := {"well": "Well", "thirsty": "Thirsty", "hungry": "Hungry",
	"cold": "Cold", "sick": "Sick", "dead": "Deceased"}

var sim: Simulation

var _date_label: Label
var _time_label: Label
var _weather_label: Label
var _creek_label: Label
var _panel: PanelContainer
var _strip: PanelContainer
var _tiles_box: Control
var _pane: PanelContainer
var _pane_title: Label
var _pane_glyph: Control
var _pane_note: Label
var _pane_scroll: ScrollContainer
## The open section's scroll (the screenshot tool scrolls it).
var _panel_scroll: ScrollContainer:
	get:
		return _pane_scroll
var _open_section := ""
var _sec_body := {}  # title -> the section's VBoxContainer in the pane
var _sec_tile := {}  # title -> {"button", "glyph", "name", "summary"}
var _gauges := {}  # resource -> {"button", "value", "bar"}
var _speed_glyphs: Array = []
var _stock_values := {}
var _family_open := ""  # the neighbor family whose card is unfolded
var _neighbor_cards := {}  # family id -> {"button", "detail"}
var _collapse_button: Button
var panel_collapsed := false
var _speed_buttons: Array[Button] = []
var _people_box: VBoxContainer
var _people_buttons := {}
var _wellbeing_label: Label
var _wellbeing_bar: ProgressBar
var _labor_label: Label
var _queue_label: Label
var _asking_box: VBoxContainer
var _drop_asked: Button
var _stock_labels := {}
var _stock_bars := {}
var _action_buttons := {}
var _priority_checks := {}
var _priority_labels := {}
var _log_label: RichTextLabel
var _routine_check: CheckBox
var _new_button: Button
var _new_armed := false

var _construction_box: VBoxContainer
var _projects_note: Label
var _build_buttons := {}
var _construction_rows := {}  # building id -> {"label", "bar", "button", "armed"}
var _placing_label: Label

var _card: PanelContainer
var _card_id := ""
var _card_kind := "person"  # or "building"
var _card_follow: Button
var _card_skills_heading: Label
var _card_garden_box: VBoxContainer
var _card_garden_for := ""
var _card_animal_box: HBoxContainer
var _card_move: Button
var _card_thatch: Button
var _way_buttons := {}  # kind id -> Button (Build section, step 47)
var _card_way_stop: Button
var _plot_bar: HBoxContainer
var _card_help_box: VBoxContainer
var _card_help_note: Label
var _card_help_buttons: Array[Button] = []
var _card_help_gift: CheckBox
var _money_label: Label
var _money_row: HBoxContainer
var _money_buttons := {}
var _animals_box: VBoxContainer
var _animal_buttons := {}
var _pasture_label: Label  # the summer pasture (step 53)
var _valley: PanelContainer  # the valley so far (step 54): the page
var _valley_cols: Array[RichTextLabel] = []
var _valley_row: HBoxContainer
var _valley_scroll: ScrollContainer
var _valley_sub: Label
var _director_label: Label  # the Game section: the director's last looks (step 55)
var _title_up := false  # the title screen (scripts/ui/title_screen.gd) is over everything: the game waits
var _way_caps: Label
var _way_label: Label
var _unit_buttons: Array = []  # the Game section's two, as [system, button]
## The experimental link to a language model (step 56; scripts/link/director_link.gd), set by main before the panel is built.
var link: Node
var _link_on: CheckBox
var _sick_on: CheckBox      # the rule for sickness, on or off (step 60)
var _sick_label: Label
var _sick_door: Button
var _sick_try: Button
var _link_address: LineEdit
var _link_model: LineEdit
var _link_models: OptionButton
var _link_status: Label
var _valley_word := ""  # the tile's words, and the day they were read
var _valley_word_key := ""
var _pasture_button: Button
var _animal_list_key := ""
var _animal_checks := {}
var _land_label: Label
var _country_map: Control   # the map of the land round the valley, and of the country (step 61)
var _country_label: Label
var _sites_box: VBoxContainer  # what the valley knows of the country, and the buttons to send somebody to look (step 62)
var _sites_sig := ""
var _country_near: Button
var _country_far: Button
var _country_check: CheckBox
var _measure_button: Button
var _measure_label: Label
var _neighbors_box: VBoxContainer
var _neighbors_key := ""
var _neighbor_buttons := {}
var _neighbor_lines := {}
var _neighbor_trade := {}
var _request: PanelContainer
var _request_title: Label
var _request_text: Label
var _request_options: VBoxContainer
var _request_scroll: ScrollContainer
var _request_queue: Array = []
var _request_current := ""
var _deal: PanelContainer
var _deal_for := ""
var _neighbor_ask := {}
var _staying_label: Label
var _deal_info: Label
var _deal_values := {}
var _deal_judgement: Label
var _deal_result: Label
var _deal_amounts := {"give": {"food": 0.0, "firewood": 0.0, "hay": 0.0, "hours": 0.0}, "get": {"food": 0.0, "firewood": 0.0, "hay": 0.0, "hours": 0.0}}
const DEAL_STEPS := {"food": 10.0, "firewood": 25.0, "hay": 100.0, "hours": 4.0}
var _modal_speed := -1
var _announce: PanelContainer
var _announce_title: Label
var _announce_text: Label
var _announce_queue: Array = []
var _water_label: Label
var _mark_button: Button
var _redraw_button: Button
var _bounds_check: CheckBox
var _claim_editing := false
var _bed_labels: Array[Label] = []
var _bed_buttons: Array = []  # per bed: Array of Buttons, one per choice in _crop_ids
var _crop_ids: Array[String] = []
var _garden_check: CheckBox
var _card_name: Label
var _card_info: Label
var _card_bars := {}
var _card_bar_labels := {}
var _card_skills: Label
var _card_history: Label
var _card_life_heading: Label
const REFRESH_EVERY := 0.1  # seconds between rewrites of the panel at the fast speeds
var _stale := true  # the simulation has changed since the panel was last written
var _refresh_wait := 0.0


func _ready() -> void:
	Units.load_preference()
	_build_hint()
	_build_placing_label()
	_build_plot_bar()
	_build_panel()
	_build_card()
	# The panel is rewritten once a frame at most, however many hours the simulation played in between; at the
	# two fast speeds, ten times a second (see _process). Rewriting it every simulated hour took more time than
	# the simulation itself once the valley had ten households.
	sim.changed.connect(func(): _stale = true)
	sim.announced.connect(_on_announced)
	_build_announce()
	_build_request()
	_build_deal()
	_build_land_deal()
	_build_states()
	_build_trade()
	_build_valley()
	sim.request_made.connect(_on_request)
	sim.world_loaded.connect(_show_pending_requests)
	sim.world_loaded.connect(_rebuild_people_list)
	_rebuild_people_list()
	_refresh()


func _process(delta: float) -> void:
	_refresh_wait -= delta
	if _stale and (_refresh_wait <= 0.0 or sim.speed < 3):
		_refresh()


func show_person(person_id: String) -> void:
	_card_id = person_id
	_card_kind = "person"
	_card.visible = true
	_refresh()


func show_visitor(visit_id: String) -> void:
	_card_id = visit_id
	_card_kind = "visitor"
	_card.visible = true
	_refresh()


func show_animal(animal_id: String) -> void:
	_card_id = animal_id
	_card_kind = "animal"
	_card.visible = true
	_refresh()


func show_building(building_id: String) -> void:
	_card_id = building_id
	_card_kind = "building"
	_card.visible = true
	_refresh()


## A path, lane or trail the player made (step 47).
func show_way(way_id: String) -> void:
	_card_id = way_id
	_card_kind = "way"
	_card.visible = true
	_refresh()


func _refresh_way_card() -> void:
	var w: Dictionary = sim.Ways.find(sim, _card_id)
	if w.is_empty():
		_card.visible = false
		return
	_card_name.text = str(w["name"])
	var lines: Array[String] = []
	for l in sim.Ways.card_lines(sim, w):
		lines.append(str(l))
	var k: Dictionary = sim.Ways.kind(str(w["kind"]))
	lines.append(str(k.get("blurb", "")))
	_card_info.text = Units.render("\n".join(PackedStringArray(lines)))
	_card_garden_box.visible = false
	_card_way_stop.visible = str(w.get("status", "")) != "complete"
	for key in _card_bars:
		_card_bar_labels[key].visible = false
		_card_bars[key].visible = false
	_card_skills.text = ""
	var hist: Array[String] = []
	for e in w.get("history", []):
		hist.append("%s — %s" % [str(e.get("date", "")), str(e.get("event", ""))])
	hist.reverse()
	_card_history.text = Units.render("\n".join(PackedStringArray(hist)))


## The Build section's path rows: what each costs, in the units shown.
func _refresh_way_buttons() -> void:
	var per := 100.0 / Units.to_display("m", 1.0)  # metres in 100 of the units shown
	for kind_id in _way_buttons:
		var k: Dictionary = sim.Ways.kind(kind_id)
		var cost := "%s h per 100 %s" % [Simulation.fmt(float(k.get("hours_per_m", 0.1)) * per), Units.label("m")]
		if float(k.get("stone_kg_per_m", 0.0)) > 0.0:
			cost += " · %s of stone" % Units.q("kg", float(k["stone_kg_per_m"]) * per)
		if bool(k.get("fells_trees", false)):
			cost += " · %s h a tree in its way" % Simulation.fmt(float(k.get("hours_per_tree", 4)))
		var b: Button = _way_buttons[kind_id]
		_set_row(b, str(k.get("label", kind_id)), cost)
		b.tooltip_text = "%s\nClick, then click its line on the ground." % str(k.get("blurb", ""))
		b.set_meta("tip", b.tooltip_text)


## The plotting hint across the top, and its buttons (step 47). An empty label hides them.
func set_plotting(label: String, instruction: String, problem: String, info: String) -> void:
	if _placing_label == null:
		return
	_placing_label.visible = label != ""
	# The buttons where the hint starts, the hint below them (it runs to three or four lines).
	_placing_label.position.y = 146.0 if label != "" else 108.0
	if _plot_bar:
		_plot_bar.visible = label != ""
		_plot_bar.position = Vector2(16, 108)
	if label == "":
		return
	var text := "Plotting a %s  ·  %s  ·  Backspace takes a point back  ·  Esc to stop" % [label.to_lower(), instruction]
	if problem != "":
		text += "\n%s" % problem
	elif info != "":
		text += "\n%s" % info
	_placing_label.text = Units.render(text)
	_placing_label.add_theme_color_override("font_color", Color(1, 0.6, 0.55) if problem != "" else Color(0.75, 1, 0.75))


# --- Modals: pause the game while open, put it back after --------------------------

func _pause_for_modal() -> void:
	if _modal_speed < 0:
		_modal_speed = sim.speed
	sim.set_speed(0)


func _resume_after_modal() -> void:
	if _announce.visible or _request.visible or _deal.visible or (_land_deal != null and _land_deal.visible) \
			or (_states != null and _states.visible) or (_trade != null and _trade.visible) or (_valley != null and _valley.visible) \
			or _title_up:
		return
	if _modal_speed >= 0:
		sim.set_speed(_modal_speed)
	_modal_speed = -1


func _place_modal(c: Control) -> void:
	c.reset_size()
	c.move_to_front()
	var view: Vector2 = get_viewport().get_visible_rect().size
	var x: float = (view.x - 340.0 - c.size.x) / 2.0
	if x < 12.0:
		x = (view.x - c.size.x) / 2.0
	c.position = Vector2(maxf(x, 0.0), maxf((view.y - c.size.y) / 2.0, 0.0))


# --- Requests from neighbours: the player's choice ---------------------------------

func _build_request() -> void:
	_request = PanelContainer.new()
	_request.theme = _panel_theme()
	_request.theme_type_variation = "Dialog"
	_request.visible = false
	add_child(_request)
	var box := _margin_box(_request)
	box.add_theme_constant_override("separation", 8)
	_request_title = Label.new()
	_request_title.theme_type_variation = "Title"
	_request_title.add_theme_font_size_override("font_size", 21)
	_request_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_request_title.custom_minimum_size = Vector2(500, 0)
	box.add_child(_request_title)
	_request_text = Label.new()
	_request_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_request_text.custom_minimum_size = Vector2(500, 0)
	_request_text.add_theme_font_size_override("font_size", 16)
	box.add_child(_request_text)
	# The choices scroll when there are more than the screen holds (who to follow: fifteen families, step 51).
	_request_scroll = ScrollContainer.new()
	_request_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_request_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_request_scroll)
	_request_options = VBoxContainer.new()
	_request_options.add_theme_constant_override("separation", 6)
	_request_scroll.add_child(_request_options)


func _on_request(req: Dictionary) -> void:
	_request_queue.append(str(req["id"]))
	_pause_for_modal()
	if not _request.visible and not _announce.visible:
		_show_next_request()


func _show_pending_requests() -> void:
	# A card that was put away (by loading a game, say) without being answered: show it again (owner, 2 Dec: "It says
	# I have one neighbor 'asking' but I can't see what is being asked").
	if _request_current != "" and not _request.visible:
		_request_current = ""
	for r in sim.requests:
		if str(r["status"]) == "pending" and not _request_queue.has(str(r["id"])) and str(r["id"]) != _request_current:
			_on_request(r)


## From the Neighbors section: show a waiting request now.
func show_request(request_id: String) -> void:
	_request_queue.erase(request_id)
	_request_queue.push_front(request_id)
	if _request.visible and _request_current != request_id:
		_request_queue.append(_request_current)
	_request.visible = false
	_request_current = ""
	_pause_for_modal()
	_show_next_request()


func _show_next_request() -> void:
	var req: Dictionary = {}
	while req.is_empty() and not _request_queue.is_empty():
		var id: String = _request_queue.pop_front()
		for r in sim.requests:
			if str(r["id"]) == id and str(r["status"]) == "pending":
				req = r
	if req.is_empty():
		_request.visible = false
		_request_current = ""
		_resume_after_modal()
		return
	_request_current = str(req["id"])
	_request_title.text = "%s  ·  %s" % [str(req["title"]), str(req["date"])]
	var body := str(req["text"])
	if str(req.get("said", "")) != "":
		# An opening the director brought forward, put in words from outside (step 56: the link to a language model).
		# The words come first, marked as what they are; the terms under them are always the game's own.
		body = "“%s”\n(Put in words by %s, a language model. What follows is the game's own.)\n\n%s" % [str(req["said"]), str(req.get("said_by", "a model")), body]
	_request_text.text = Units.render(body)
	for child in _request_options.get_children():
		_request_options.remove_child(child)
		child.queue_free()
	_request_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_request_scroll.custom_minimum_size = Vector2.ZERO
	for o in req["options"]:
		var b := _button(Units.render(str(o["label"])))
		b.custom_minimum_size = Vector2(500, 34)
		b.pressed.connect(_answer_request.bind(str(req["id"]), str(o["id"])))
		_request_options.add_child(b)
		var d := Label.new()
		d.text = Units.render(str(o.get("detail", "")))
		d.add_theme_font_size_override("font_size", 13)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size = Vector2(500, 0)
		_request_options.add_child(d)
	_request.visible = true
	_place_modal(_request)
	var view: Vector2 = get_viewport().get_visible_rect().size
	if _request.size.y > view.y - 24.0:
		var rest: float = _request.size.y - _request_options.get_combined_minimum_size().y
		_request_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		_request_scroll.custom_minimum_size = Vector2(0, maxf(view.y - 24.0 - rest, 120.0))
		_request_scroll.scroll_vertical = 0
		_place_modal(_request)


func _answer_request(request_id: String, option_id: String) -> void:
	sim.Exchange.answer(sim, request_id, option_id)
	_request.visible = false
	_request_current = ""
	if not _request_queue.is_empty():
		_show_next_request()
		# (Only if one was still waiting: the rest of the queue may have been answered already, and an old card
		# with its buttons was being left on screen. Found in the step 41-42 playthrough.)
		if _request_current != "":
			_refresh()
			return
	_resume_after_modal()
	_refresh()


# --- A deal the player proposes ------------------------------------------------------

func _build_deal() -> void:
	_deal = PanelContainer.new()
	_deal.theme = _panel_theme()
	_deal.theme_type_variation = "Dialog"
	_deal.visible = false
	add_child(_deal)
	var box := _margin_box(_deal)
	box.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.set_meta("deal_title", true)
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 21)
	box.add_child(title)
	_deal_info = Label.new()
	_deal_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deal_info.custom_minimum_size = Vector2(520, 0)
	_deal_info.add_theme_font_size_override("font_size", 14)
	box.add_child(_deal_info)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	box.add_child(grid)
	for side in ["give", "get"]:
		var col := VBoxContainer.new()
		var head := Label.new()
		head.text = sim.our("The Hales give" if side == "give" else "The Hales get")
		head.add_theme_font_size_override("font_size", 15)
		col.add_child(head)
		for good in ["food", "firewood", "hay", "hours"]:
			var row := HBoxContainer.new()
			var name_l := Label.new()
			name_l.text = {"food": "Food", "firewood": "Firewood", "hay": "Hay", "hours": "Work (hours)"}[good]
			name_l.custom_minimum_size = Vector2(110, 0)
			row.add_child(name_l)
			var minus := _button("−")
			minus.custom_minimum_size = Vector2(30, 28)
			minus.pressed.connect(_deal_step.bind(side, good, -1.0))
			row.add_child(minus)
			var v := Label.new()
			v.custom_minimum_size = Vector2(80, 0)
			v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			row.add_child(v)
			_deal_values[side + ":" + good] = v
			var plus := _button("+")
			plus.custom_minimum_size = Vector2(30, 28)
			plus.pressed.connect(_deal_step.bind(side, good, 1.0))
			row.add_child(plus)
			col.add_child(row)
		grid.add_child(col)
	_deal_judgement = Label.new()
	_deal_judgement.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deal_judgement.custom_minimum_size = Vector2(520, 0)
	box.add_child(_deal_judgement)
	_deal_result = Label.new()
	_deal_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deal_result.custom_minimum_size = Vector2(520, 0)
	_deal_result.add_theme_color_override("font_color", Color(0.85, 0.92, 0.7))
	box.add_child(_deal_result)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	var propose := _button("Propose")
	propose.custom_minimum_size = Vector2(140, 34)
	propose.pressed.connect(_deal_propose)
	buttons.add_child(propose)
	var close := _button("Close")
	close.custom_minimum_size = Vector2(110, 34)
	close.pressed.connect(_deal_close)
	buttons.add_child(close)
	box.add_child(buttons)


func _open_deal(nid: String) -> void:
	_deal_for = nid
	for side in _deal_amounts:
		for good in _deal_amounts[side]:
			_deal_amounts[side][good] = 0.0
	_deal_result.text = ""
	_pause_for_modal()
	_deal.visible = true
	_deal_refresh()
	_place_modal(_deal)


## The Hales ask a neighbour for food: the deal window, filled in with a fair start.
func _ask_for_food(nid: String) -> void:
	_open_deal(nid)
	var a: Dictionary = sim.Exchange.food_ask(sim, nid)
	if float(a["food"]) <= 0.0:
		_deal_result.text = "They have no food to spare just now."
		return
	_deal_amounts["get"]["food"] = float(a["food"])
	_deal_amounts["give"]["hours"] = float(a["hours"])
	_deal_refresh()


func _deal_step(side: String, good: String, dir: float) -> void:
	var v: float = float(_deal_amounts[side][good]) + dir * float(DEAL_STEPS[good])
	_deal_amounts[side][good] = maxf(v, 0.0)
	_deal_result.text = ""
	_deal_refresh()


func _deal_refresh() -> void:
	var n: Dictionary = sim.Settlers.find(sim, _deal_for)
	if n.is_empty():
		return
	for c in _deal.get_child(0).get_child(0).get_children():
		if c is Label and c.has_meta("deal_title"):
			(c as Label).text = "A deal with the %s" % sim.Settlers.plural(n)
	var X = sim.Exchange
	var info := "The %s have %s of food (%d days) and %s of firewood. They think the %s are %s." % [sim.Settlers.plural(n),
		Simulation.tok("kg", X.has(sim, _deal_for, "food")), floori(X.days_of(sim, _deal_for, "food")),
		Simulation.tok("kg", X.has(sim, _deal_for, "firewood")), sim.household.plural(), X.regard_label(sim, n)]
	if not sim.Cattle.herd(n).is_empty():
		info += " They have %s of hay; beyond the winter ahead they could spare %s." % [Simulation.tok("kg", X.has(sim, _deal_for, "hay")), Simulation.tok("kg", sim.Cattle.hay_spare(sim, n))]
	var owe: float = X.hours_owed(sim, _deal_for, "hales")
	if owe > 0.0:
		info += " They owe you %d hours of work." % roundi(owe)
	info += "\nYou have %s of food, %s of firewood and %s of hay (%s beyond your own winter). Work you give is done by your household over the next weeks; work they give, they come and do." % [
		Simulation.tok("kg", float(sim.stock["food"])), Simulation.tok("kg", float(sim.stock["firewood"])),
		Simulation.tok("kg", float(sim.stock.get("hay", 0.0))), Simulation.tok("kg", sim.hay_spare())]
	_deal_info.text = Units.render(info)
	for key in _deal_values:
		var parts: PackedStringArray = str(key).split(":")
		var amt: float = float(_deal_amounts[parts[0]][parts[1]])
		(_deal_values[key] as Label).text = Units.render(("%d h" % roundi(amt)) if parts[1] == "hours" else Simulation.tok("kg", amt))
	var j: Dictionary = X.judge(sim, _deal_for, _deal_amounts["give"], _deal_amounts["get"])
	_deal_judgement.text = Units.render(("They'd accept: " if bool(j["ok"]) else "They'd say no: ") + str(j["reason"]))


func _deal_propose() -> void:
	var j: Dictionary = sim.Exchange.propose(sim, _deal_for, _deal_amounts["give"].duplicate(), _deal_amounts["get"].duplicate())
	if bool(j["ok"]):
		_deal_result.text = Units.render(str(j.get("text", "Done.")))
		for side in _deal_amounts:
			for good in _deal_amounts[side]:
				_deal_amounts[side][good] = 0.0
	else:
		_deal_result.text = Units.render("They say no. " + str(j["reason"]))
	_deal_refresh()
	_refresh()


func _deal_close() -> void:
	_deal.visible = false
	_resume_after_modal()


# --- Trading land (step 30) ------------------------------------------------------------

var _land_deal: PanelContainer
var _ld := {"nid": "", "kind": "buy", "edge": "back", "m": 20.0, "pay": {"food": 0.0, "firewood": 0.0, "hay": 0.0, "hours": 0.0}}
var _ld_who: OptionButton
var _ld_kind: OptionButton
var _ld_edge: OptionButton
var _ld_m: Label
var _ld_pay_head: Label
var _ld_pay: Dictionary = {}
var _ld_info: Label
var _ld_judge: Label
var _ld_result: Label
const LAND_KIND_TEXT := {"buy": "Buy a strip of their claim", "sell": "Sell them a strip of yours", "way_get": "Buy a right of way across their claim", "way_give": "Grant them a right of way across yours"}
const LAND_STEPS := {"food": 10.0, "firewood": 25.0, "hay": 100.0, "hours": 4.0}


func _build_land_deal() -> void:
	_land_deal = PanelContainer.new()
	_land_deal.theme = _panel_theme()
	_land_deal.theme_type_variation = "Dialog"
	_land_deal.visible = false
	add_child(_land_deal)
	var box := _margin_box(_land_deal)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Trade land"
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 21)
	box.add_child(title)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	box.add_child(grid)
	var pick := func(label: String) -> OptionButton:
		var l := Label.new()
		l.text = label
		grid.add_child(l)
		var o := OptionButton.new()
		o.focus_mode = Control.FOCUS_NONE
		o.custom_minimum_size = Vector2(330, 0)
		grid.add_child(o)
		return o
	_ld_who = pick.call("With")
	_ld_who.item_selected.connect(func(i: int): _ld["nid"] = str(_ld_who.get_item_metadata(i)); _land_refresh())
	_ld_kind = pick.call("What")
	for k in LAND_KIND_TEXT:
		_ld_kind.add_item(LAND_KIND_TEXT[k])
		_ld_kind.set_item_metadata(_ld_kind.item_count - 1, k)
	_ld_kind.item_selected.connect(func(i: int): _ld["kind"] = str(_ld_kind.get_item_metadata(i)); _land_refresh())
	_ld_edge = pick.call("Where")
	for e in ["back", "north", "south"]:
		_ld_edge.add_item(str(sim.Land.EDGE_TEXT[e]).capitalize())
		_ld_edge.set_item_metadata(_ld_edge.item_count - 1, e)
	_ld_edge.item_selected.connect(func(i: int): _ld["edge"] = str(_ld_edge.get_item_metadata(i)); _land_refresh())
	var wl := Label.new()
	wl.text = "How wide"
	grid.add_child(wl)
	var wrow := HBoxContainer.new()
	var wm := _button("−")
	wm.pressed.connect(func(): _ld["m"] = maxf(float(_ld["m"]) - 5.0, 5.0); _land_refresh())
	wrow.add_child(wm)
	_ld_m = Label.new()
	_ld_m.custom_minimum_size = Vector2(90, 0)
	_ld_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wrow.add_child(_ld_m)
	var wp := _button("+")
	wp.pressed.connect(func(): _ld["m"] = float(_ld["m"]) + 5.0; _land_refresh())
	wrow.add_child(wp)
	grid.add_child(wrow)
	_ld_pay_head = Label.new()
	_ld_pay_head.add_theme_font_size_override("font_size", 15)
	box.add_child(_ld_pay_head)
	for g in ["food", "firewood", "hay", "hours"]:
		var row := HBoxContainer.new()
		var nl := Label.new()
		nl.text = {"food": "Food", "firewood": "Firewood", "hay": "Hay", "hours": "Work (hours)"}[g]
		nl.custom_minimum_size = Vector2(110, 0)
		row.add_child(nl)
		var minus := _button("−")
		minus.pressed.connect(func(): _ld["pay"][g] = maxf(float(_ld["pay"][g]) - float(LAND_STEPS[g]), 0.0); _land_refresh())
		row.add_child(minus)
		var v := Label.new()
		v.custom_minimum_size = Vector2(90, 0)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(v)
		_ld_pay[g] = v
		var plus := _button("+")
		plus.pressed.connect(func(): _ld["pay"][g] = float(_ld["pay"][g]) + float(LAND_STEPS[g]); _land_refresh())
		row.add_child(plus)
		box.add_child(row)
	_ld_info = _wrapping_label(13)
	_ld_info.custom_minimum_size = Vector2(460, 0)
	box.add_child(_ld_info)
	_ld_judge = _wrapping_label(14)
	_ld_judge.custom_minimum_size = Vector2(460, 0)
	box.add_child(_ld_judge)
	_ld_result = _wrapping_label(14)
	_ld_result.custom_minimum_size = Vector2(460, 0)
	_ld_result.add_theme_color_override("font_color", Color(0.85, 0.92, 0.7))
	box.add_child(_ld_result)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	buttons.add_theme_constant_override("separation", 10)
	var propose := _button("Propose")
	propose.custom_minimum_size = Vector2(140, 34)
	propose.pressed.connect(_land_propose)
	buttons.add_child(propose)
	var close := _button("Close")
	close.custom_minimum_size = Vector2(110, 34)
	close.pressed.connect(_land_close)
	buttons.add_child(close)
	box.add_child(buttons)


func _open_land_deal() -> void:
	_ld_who.clear()
	for n in sim.neighbors:
		if n.has("left") or sim.Settlers.living(n).is_empty():
			continue
		_ld_who.add_item("The %s" % sim.Settlers.plural(n))
		_ld_who.set_item_metadata(_ld_who.item_count - 1, str(n["id"]))
	if _ld_who.item_count == 0:
		return
	_ld_who.select(0)
	_ld["nid"] = str(_ld_who.get_item_metadata(0))
	for g in _ld["pay"]:
		_ld["pay"][g] = 0.0
	_ld_result.text = ""
	_pause_for_modal()
	_land_deal.visible = true
	_land_refresh()
	_land_deal.reset_size()
	_land_deal.move_to_front()
	_land_deal.position = Vector2(12, 96)


func _land_refresh() -> void:
	if _land_deal == null or not _land_deal.visible:
		return
	var L = sim.Land
	var nid := str(_ld["nid"])
	var kind := str(_ld["kind"])
	_ld_m.text = Units.q("m", float(_ld["m"]))
	var hales_pay := kind in ["buy", "way_get"]
	_ld_pay_head.text = "The %s give" % sim.household.plural() if hales_pay else "The %s get" % sim.household.plural()
	for g in _ld_pay:
		var a := float(_ld["pay"][g])
		(_ld_pay[g] as Label).text = ("%d h" % roundi(a)) if g == "hours" else Units.render(Simulation.tok("kg", a))
	var d: Dictionary = L.describe(sim, nid, kind, str(_ld["edge"]), float(_ld["m"]))
	var n: Dictionary = sim.Settlers.find(sim, nid)
	var info := ""
	if d.has("strip"):
		var st: Dictionary = d["strip"]
		var area := float(st["width"]) * float(st["depth"])
		info = "%s: %s (%s × %s)%s. " % ["A right of way" if kind.begins_with("way") else "The strip", Units.q("land", area), Units.q("m", float(st["width"])), Units.q("m", float(st["depth"])),
			", marked on the ground in green"]
		var worth: float = L.land_value(sim, area) if not kind.begins_with("way") else L.way_value(sim, st)
		info += "Worth about %s of food (or the work or goods it's worth); whoever gives it up values it a quarter higher." % Units.q("kg", worth)
		land_preview.emit(sim.claim_corners(st))
	else:
		land_preview.emit([])
	if not n.is_empty():
		info += " They think the %s are %s." % [sim.household.plural(), sim.Exchange.regard_label(sim, n)]
	_ld_info.text = Units.render(info)
	var j: Dictionary = L.judge(sim, nid, kind, str(_ld["edge"]), float(_ld["m"]), _ld["pay"])
	_ld_judge.text = Units.render(("They'd accept: " if bool(j["ok"]) else "They'd say no: ") + str(j["reason"]))


func _land_propose() -> void:
	var j: Dictionary = sim.Land.propose(sim, str(_ld["nid"]), str(_ld["kind"]), str(_ld["edge"]), float(_ld["m"]), _ld["pay"].duplicate())
	if bool(j["ok"]):
		_ld_result.text = Units.render(str(j.get("text", "Done.")))
		for g in _ld["pay"]:
			_ld["pay"][g] = 0.0
	else:
		_ld_result.text = Units.render(str(j["reason"]))
	_land_refresh()


func _land_close() -> void:
	_land_deal.visible = false
	land_preview.emit([])
	_resume_after_modal()


# --- Trade at Jonas Reed's counter (step 36) ---------------------------------------------

var _trade: PanelContainer
var _tr_list: VBoxContainer
var _tr_note: Label
var _tr_head: Label
var _tr_title: Label
var _trade_button: Button


func _build_trade() -> void:
	_trade = PanelContainer.new()
	_trade.theme = _panel_theme()
	_trade.theme_type_variation = "Dialog"
	_trade.visible = false
	add_child(_trade)
	var box := _margin_box(_trade)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Reed's"
	_tr_title = title
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 21)
	box.add_child(title)
	_tr_head = _wrapping_label(13)
	_tr_head.custom_minimum_size = Vector2(520, 0)
	box.add_child(_tr_head)
	_tr_list = VBoxContainer.new()
	_tr_list.add_theme_constant_override("separation", 4)
	box.add_child(_tr_list)
	_tr_note = _wrapping_label(13)
	_tr_note.custom_minimum_size = Vector2(520, 0)
	box.add_child(_tr_note)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var close := _button("Close")
	close.custom_minimum_size = Vector2(110, 34)
	close.pressed.connect(_trade_close)
	buttons.add_child(close)
	box.add_child(buttons)


func _open_trade() -> void:
	_tr_note.text = ""
	_pause_for_modal()
	_trade.visible = true
	_trade_refresh()
	_trade.reset_size()
	_trade.move_to_front()
	_trade.position = Vector2(12, 96)


func _trade_close() -> void:
	_trade.visible = false
	_resume_after_modal()


func _trade_refresh() -> void:
	for c in _tr_list.get_children():
		_tr_list.remove_child(c)
		c.queue_free()
	var head: Array = sim.Trader.lines(sim)
	if sim.Trader.followed(sim):
		# Behind the counter (step 52): the player keeps the store; his standing orders, one row each.
		_tr_title.text = "Behind the counter"
		_tr_head.text = Units.render("\n".join(PackedStringArray(head)))
		for row_def in [["prices", "Prices", [["low", "Low"], ["fair", "Fair"], ["dear", "Dear"]], "What the families and the road pay. Dear brings more in and costs their good will; low the other way."],
				["credit", "Credit", [["cash", "Cash only"], ["standing", "By standing"], ["open", "Open-handed"]], "On your book until harvest: nobody, as each family has proved good for it, or nearly anyone, twice as far."],
				["restock", "From Haldane", [["less", "Half"], ["usual", "The usual"], ["more", "Half again"]], "The wagon's flour and salt each month, paid from the till."]]:
			var key := str(row_def[0])
			var row := VBoxContainer.new()
			row.add_theme_constant_override("separation", 3)
			var info := Label.new()
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info.custom_minimum_size = Vector2(500, 0)
			info.text = "%s: %s" % [str(row_def[1]), str(row_def[3])]
			info.add_theme_font_size_override("font_size", 13)
			row.add_child(info)
			var picks := HBoxContainer.new()
			picks.add_theme_constant_override("separation", 6)
			for choice in row_def[2]:
				var val := str(choice[0])
				var b := _button(str(choice[1]))
				b.custom_minimum_size = Vector2(120, 30)
				b.toggle_mode = true
				b.button_pressed = sim.Trader.policy(sim, key) == val
				b.pressed.connect(func():
					sim.Trader.set_policy(sim, key, val)
					_tr_note.text = ""
					_trade_refresh())
				picks.add_child(b)
			row.add_child(picks)
			_tr_list.add_child(row)
		_trade.reset_size()
		return
	_tr_title.text = "Reed's"
	head.append(sim.owns("The %s' purse: %s" % [sim.household.plural(), sim.Money.dollars(int(sim.Money.purse(sim).get("cents", 0)))]))
	_tr_head.text = Units.render("\n".join(PackedStringArray(head)))
	for o in sim.Trader.offers(sim):
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(380, 0)
		info.text = Units.render("%s\n%s" % [str(o["label"]), str(o.get("detail", ""))])
		info.add_theme_font_size_override("font_size", 13)
		row.add_child(info)
		var b := _button("Sell" if str(o["id"]).begins_with("sell_") else "Buy")
		b.custom_minimum_size = Vector2(80, 30)
		b.disabled = not bool(o.get("ok", false))
		var oid := str(o["id"])
		b.pressed.connect(func():
			_tr_note.text = Units.render(sim.Trader.trade(sim, oid))
			_trade_refresh())
		row.add_child(b)
		_tr_list.add_child(row)
	_trade.reset_size()


# --- Saved states: "Save as…" and the list to load from -----------------------------

var _states: PanelContainer
var _st_name: LineEdit
var _st_list: VBoxContainer
var _st_note: Label
var _st_show_auto: CheckBox
var _st_armed := ""  # "load:<file>" or "delete:<file>" waiting for the second click


func _build_states() -> void:
	_states = PanelContainer.new()
	_states.theme = _panel_theme()
	_states.theme_type_variation = "Dialog"
	_states.visible = false
	add_child(_states)
	var box := _margin_box(_states)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Saves"
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 21)
	box.add_child(title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_st_name = LineEdit.new()
	_st_name.placeholder_text = "Name this moment (e.g. before the Pratts' raising)"
	_st_name.custom_minimum_size = Vector2(380, 0)
	_st_name.text_submitted.connect(func(_t: String): _states_save_as())
	row.add_child(_st_name)
	var save_as := _button("Save as")
	save_as.custom_minimum_size = Vector2(100, 32)
	save_as.pressed.connect(_states_save_as)
	row.add_child(save_as)
	box.add_child(row)
	_st_show_auto = CheckBox.new()
	_st_show_auto.text = "Also show the ones kept automatically (the 1st of each month, and before each load)"
	_st_show_auto.focus_mode = Control.FOCUS_NONE
	_st_show_auto.add_theme_font_size_override("font_size", 13)
	_st_show_auto.toggled.connect(func(_on: bool): _states_refresh())
	box.add_child(_st_show_auto)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(560, 330)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_st_list = VBoxContainer.new()
	_st_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_st_list.add_theme_constant_override("separation", 4)
	scroll.add_child(_st_list)
	_st_note = _wrapping_label(13)
	_st_note.custom_minimum_size = Vector2(560, 0)
	box.add_child(_st_note)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	var close := _button("Close")
	close.custom_minimum_size = Vector2(110, 34)
	close.pressed.connect(_states_close)
	buttons.add_child(close)
	box.add_child(buttons)


func _open_states() -> void:
	_st_name.text = ""
	_st_armed = ""
	_st_note.text = "Loading a save makes it the game you're playing; what you were playing is kept first, under \"Before loading…\"."
	_pause_for_modal()
	_states.visible = true
	_states_refresh()
	_states.reset_size()
	_states.move_to_front()
	_states.position = Vector2(12, 96)
	_st_name.grab_focus()


func _states_close() -> void:
	_st_name.release_focus()
	_states.visible = false
	_resume_after_modal()


func _states_save_as() -> void:
	var f := sim.save_state(_st_name.text)
	if f != "":
		_st_note.text = "Saved: %s, %s." % [sim.clock.date_text(), sim.clock.time_text()]
		_st_name.text = ""
	_states_refresh()


const STATE_KIND_TEXT := {"named": "", "monthly": "kept on the 1st", "before": "kept before a load"}


func _states_refresh() -> void:
	for c in _st_list.get_children():
		c.queue_free()
	var shown := 0
	for e in sim.list_states():
		var kind := str(e.get("kind", "named"))
		if kind != "named" and not _st_show_auto.button_pressed:
			continue
		shown += 1
		var fname := str(e["file"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.custom_minimum_size = Vector2(330, 0)
		var saved := str(e.get("saved_at", "")).replace("T", " ").substr(0, 16)
		var k := str(STATE_KIND_TEXT.get(kind, kind))
		info.text = "%s\n%s, %s%s  ·  saved %s" % [str(e.get("label", fname)), str(e.get("date", "")), str(e.get("time", "")), ("  ·  " + k) if k != "" else "", saved]
		info.add_theme_font_size_override("font_size", 13)
		row.add_child(info)
		var lb := _button("Sure? Load" if _st_armed == "load:" + fname else "Load")
		lb.custom_minimum_size = Vector2(96, 30)
		lb.pressed.connect(func(): _states_click("load", fname))
		row.add_child(lb)
		var db := _button("Sure? Delete" if _st_armed == "delete:" + fname else "Delete")
		db.custom_minimum_size = Vector2(96, 30)
		db.pressed.connect(func(): _states_click("delete", fname))
		row.add_child(db)
		_st_list.add_child(row)
	if shown == 0:
		var l := Label.new()
		l.text = "Nothing saved by name yet. Name this moment above and press Save as."
		l.add_theme_font_size_override("font_size", 13)
		_st_list.add_child(l)


func _states_click(what: String, fname: String) -> void:
	if _st_armed != what + ":" + fname:
		_st_armed = what + ":" + fname
		_states_refresh()
		return
	_st_armed = ""
	if what == "delete":
		sim.delete_state(fname)
		_st_note.text = "Deleted."
		_states_refresh()
		return
	if sim.load_state(fname):
		_states_close()
	else:
		_st_note.text = "That save couldn't be loaded."
		_states_refresh()


# --- The title screen (step 57) is its own thing, scripts/ui/title_screen.gd. What it needs of the panels: ---------

## The title screen has gone up over everything, or come down: the game waits behind it as behind any page, and goes
## on at the speed it had.
func hold_for_title(on: bool) -> void:
	_title_up = on
	if on:
		_pause_for_modal()
	else:
		_resume_after_modal()


## Esc. Puts away what is being read (the list of saves, the valley's page; else the card of a person, an animal,
## a building or a way). A question that wants an answer (a request, a bargain) stays where it is. False when there
## was nothing up at all: main.gd then brings the title screen.
func escape() -> bool:
	if _states != null and _states.visible:
		_states_close()
	elif _valley != null and _valley.visible:
		open_valley(false)
	elif _announce.visible or _request.visible or _deal.visible or (_land_deal != null and _land_deal.visible) \
			or (_trade != null and _trade.visible):
		pass
	elif _card != null and _card.visible:
		_card.visible = false
		_card_id = ""
	else:
		return false
	return true


## The units were changed somewhere else (the title screen): every figure on the panels again, and the Game
## section's own two buttons.
func units_set() -> void:
	for u in _unit_buttons:
		if is_instance_valid(u[1]):
			(u[1] as Button).set_pressed_no_signal(Units.system == str(u[0]))
	_refresh_way_buttons()
	_refresh()
	units_changed.emit()


# --- The valley so far (step 54): a page that pauses the game while it's read ---------

## Seven kinds of trait, each line read from the valley's own record with its date (scripts/simulation/traits.gd).
## Two columns where the window has room for them, one where it hasn't.
func _build_valley() -> void:
	_valley = PanelContainer.new()
	_valley.theme = _panel_theme()
	_valley.theme_type_variation = "Dialog"
	_valley.visible = false
	add_child(_valley)
	var box := _margin_box(_valley)
	box.add_theme_constant_override("separation", 6)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(Glyph.make("valley", UiTheme.GOLD, 20))
	var title := Label.new()
	title.text = "The valley so far"
	title.theme_type_variation = "Title"
	title.add_theme_font_size_override("font_size", 21)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close := _button("Close")
	close.custom_minimum_size = Vector2(96, 30)
	close.pressed.connect(func(): open_valley(false))
	head.add_child(close)
	box.add_child(head)
	_valley_sub = _wrapping_label(12)
	_valley_sub.theme_type_variation = "Faint"
	box.add_child(_valley_sub)
	box.add_child(HSeparator.new())
	_valley_scroll = ScrollContainer.new()
	_valley_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(_valley_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 12)  # room for the scroll bar
	_valley_scroll.add_child(margin)
	_valley_row = HBoxContainer.new()
	_valley_row.add_theme_constant_override("separation", 26)
	margin.add_child(_valley_row)
	for i in 2:
		var l := RichTextLabel.new()
		l.bbcode_enabled = true
		l.fit_content = true
		l.scroll_active = false
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		l.add_theme_constant_override("line_separation", 3)
		_valley_row.add_child(l)
		_valley_cols.append(l)


## Opens the page (or closes it). The record is read when it opens; the game waits while it's read.
func open_valley(on := true) -> void:
	var tile: Dictionary = _sec_tile[VALLEY[0]]
	tile["button"].set_pressed_no_signal(on)
	tile["glyph"].color = UiTheme.GOLD if on else UiTheme.INK3
	tile["name"].add_theme_color_override("font_color", UiTheme.GOLD if on else UiTheme.INK2)
	if not on:
		_valley.visible = false
		_resume_after_modal()
		return
	var view: Vector2 = get_viewport().get_visible_rect().size
	var room := view.x - PANEL_WIDTH - 44.0  # beside the panel
	var two := room >= 820.0
	var col_w := clampf((room - 70.0) / 2.0, 380.0, 460.0) if two else clampf(room - 50.0, 300.0, 620.0)
	var kinds: Array = Traits.read(sim)
	# The longer half on the left: how it began, how it decides and how it treats people; the rest on the right.
	var halves: Array = [kinds.slice(0, 3), kinds.slice(3)] if two else [kinds, []]
	for i in 2:
		var l: RichTextLabel = _valley_cols[i]
		l.visible = not (halves[i] as Array).is_empty()
		l.custom_minimum_size = Vector2(col_w, 0)
		l.text = _valley_text(halves[i])
	_valley_sub.custom_minimum_size = Vector2(col_w * (2.0 if two else 1.0), 0)
	_valley_sub.text = "%s  ·  %s. What the valley's own record adds up to, each line with its date. Nothing here is chosen and nothing here is a reward: it's the history, said plainly." % [
		sim.clock.date_text(), Traits.summary(sim)]
	_pause_for_modal()
	_valley.visible = true
	_valley_scroll.custom_minimum_size = Vector2(0, 0)
	_valley_scroll.scroll_vertical = 0
	_fit_valley.call_deferred(view)


## As tall as what's in it, up to the window's height; past that it scrolls. Beside the panel, not over it.
func _fit_valley(view: Vector2) -> void:
	var content: float = _valley_row.get_combined_minimum_size().y + 8.0
	_valley_scroll.custom_minimum_size = Vector2(_valley_row.get_combined_minimum_size().x + 14.0, minf(content, maxf(view.y - 170.0, 160.0)))
	_valley.reset_size()
	_valley.move_to_front()
	_valley.position = Vector2(maxf((view.x - PANEL_WIDTH - 20.0 - _valley.size.x) / 2.0, 8.0), maxf((view.y - _valley.size.y) / 2.0, 8.0))


func _valley_text(kinds: Array) -> String:
	var gold := UiTheme.GOLD.darkened(0.1).to_html(false)
	var grey := UiTheme.INK3.to_html(false)
	var out := PackedStringArray()
	for sec in kinds:
		if not out.is_empty():
			out.append("")
		out.append("[font_size=12][color=#%s]%s[/color][/font_size]" % [gold, str(sec["title"]).to_upper()])
		if (sec["lines"] as Array).is_empty():
			out.append("[color=#%s]Nothing yet.[/color]" % grey)
		for l in sec["lines"]:
			var text := Units.render(str(l["text"])).replace("[", "[lb]")
			var date := str(l["date"])
			if bool(l.get("reading", false)):
				text = "[color=#%s]%s[/color]" % [UiTheme.GOLD.to_html(false), text]  # how the valley decides: the line the rest leads to
			out.append(("[color=#%s]%s[/color]   %s" % [grey, date, text]) if date != "" else text)
	return "\n".join(out)


# --- Announcements: a pop-up that pauses the game ---------------------------------

func _build_announce() -> void:
	_announce = PanelContainer.new()
	_announce.theme = _panel_theme()
	_announce.theme_type_variation = "Dialog"
	_announce.visible = false
	_announce.set_anchors_preset(Control.PRESET_CENTER)
	_announce.custom_minimum_size = Vector2(520, 0)
	_announce.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_announce.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_announce)
	var box := _margin_box(_announce)
	box.add_theme_constant_override("separation", 10)
	_announce_title = Label.new()
	_announce_title.theme_type_variation = "Title"
	_announce_title.add_theme_font_size_override("font_size", 21)
	_announce_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_announce_title.custom_minimum_size = Vector2(480, 0)
	box.add_child(_announce_title)
	_announce_text = Label.new()
	_announce_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_announce_text.custom_minimum_size = Vector2(480, 0)
	_announce_text.add_theme_font_size_override("font_size", 16)
	box.add_child(_announce_text)
	var ok := _button("Continue")
	ok.custom_minimum_size = Vector2(160, 36)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_END
	ok.pressed.connect(_close_announce)
	box.add_child(ok)


func _on_announced(title: String, text: String) -> void:
	_announce_queue.append([title, text])
	if not _announce.visible:
		_pause_for_modal()
		_show_next_announce()


func _show_next_announce() -> void:
	if _announce_queue.is_empty():
		return
	var a: Array = _announce_queue.pop_front()
	_announce_title.text = "%s  ·  %s" % [str(a[0]), sim.clock.date_text()]
	_announce_text.text = Units.render(str(a[1]))
	_announce.visible = true
	_announce.reset_size()
	_announce.move_to_front()
	# Centre it in the view left of the side panel (340 px), so the panel never covers it.
	var view: Vector2 = get_viewport().get_visible_rect().size
	var room_w: float = view.x - 340.0
	var x: float = (room_w - _announce.size.x) / 2.0
	if x < 12.0:
		x = (view.x - _announce.size.x) / 2.0
	_announce.position = Vector2(maxf(x, 0.0), maxf((view.y - _announce.size.y) / 2.0, 0.0))


func _close_announce() -> void:
	_announce.visible = false
	if not _announce_queue.is_empty():
		_show_next_announce()
		return
	if not _request_queue.is_empty():
		_show_next_request()
		return
	_resume_after_modal()


## Hint across the top while redrawing the claim.
func set_claim_editing(on: bool, instruction: String, problem: String, info: String) -> void:
	_claim_editing = on
	if _placing_label == null:
		return
	_placing_label.visible = on
	if not on:
		return
	var text := "Redrawing your claim  ·  %s  ·  thumb wheel or Z / X to turn  ·  right-click or Esc to cancel" % instruction
	if problem != "":
		text += "\n%s" % problem
	elif info != "":
		text += "\n%s" % info
	_placing_label.text = text
	_placing_label.add_theme_color_override("font_color", Color(1, 0.6, 0.55) if problem != "" else Color(0.75, 1, 0.75))


## Build mode hint across the top of the screen. Empty label hides it.
func set_placing(label: String, problem: String, info := "") -> void:
	if _placing_label == null:
		return
	_placing_label.visible = label != ""
	var text := "Placing: %s  ·  left-click to place  ·  thumb wheel or Z / X to rotate  ·  right-click or Esc to cancel" % label
	if problem != "":
		text += "\n%s" % problem
	elif info != "":
		text += "\n%s" % info
	_placing_label.text = text
	_placing_label.add_theme_color_override("font_color", Color(1, 0.6, 0.55) if problem != "" else Color(0.75, 1, 0.75))


# --- Layout ----------------------------------------------------------------

func _build_plot_bar() -> void:
	_plot_bar = HBoxContainer.new()
	_plot_bar.theme = _panel_theme()
	_plot_bar.position = Vector2(16, 108)
	_plot_bar.add_theme_constant_override("separation", 6)
	_plot_bar.visible = false
	for spec in [["Finish", "finish"], ["Take back a point", "undo"], ["Stop plotting", "cancel"]]:
		var b := _button(spec[0])
		var what: String = spec[1]
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(func(): plot_command.emit(what))
		_plot_bar.add_child(b)
	add_child(_plot_bar)


func _build_placing_label() -> void:
	_placing_label = Label.new()
	_placing_label.position = Vector2(16, 108)
	_placing_label.custom_minimum_size = Vector2(820, 0)
	_placing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_placing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_placing_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_placing_label.add_theme_constant_override("outline_size", 6)
	_placing_label.add_theme_font_size_override("font_size", 16)
	_placing_label.visible = false
	add_child(_placing_label)


func _build_hint() -> void:
	var chip := PanelContainer.new()
	chip.theme = _panel_theme()
	chip.theme_type_variation = "Masthead"
	chip.position = Vector2(10, 10)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chip)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 1)
	chip.add_child(v)
	var brand := Label.new()
	brand.theme_type_variation = "Caps"
	brand.add_theme_color_override("font_color", UiTheme.GOLD)
	brand.text = "SETTLEMENT %s" % str(ProjectSettings.get_setting("application/config/version", ""))
	v.add_child(brand)
	var keys := Label.new()
	keys.theme_type_variation = "Faint"
	keys.text = "Scroll: zoom · Thumb wheel: rotate · Right-drag: orbit · Wheel-click drag: pan · WASD: move\nClick a person or animal to see them · Space: pause · 1–4: speed · Tab: panel · Esc: menu"
	v.add_child(keys)


func _panel_theme() -> Theme:
	return UiTheme.make()


## The side panel (step 44, owner: "too busy... click on a section and ONLY that section emerges, then you
## collapse"). Solid, from top to bottom: the masthead (time, date, weather, the creek, the speed), a strip of
## gauges (days of water, food, firewood and hay), twelve section tiles, and below them the one section that's
## open. Click a tile to open its section, click it again (or the fold mark) to put it away. The panel is as
## tall as what's open, never taller than the window; only the open section scrolls.
func _build_panel() -> void:
	var panel := PanelContainer.new()
	_panel = panel
	panel.theme = _panel_theme()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP  # the wheel over the panel doesn't zoom the valley
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.anchor_top = 0.0
	panel.anchor_bottom = 0.0
	panel.offset_left = -PANEL_WIDTH - 10.0
	panel.offset_right = -10.0
	panel.offset_top = 10.0
	panel.offset_bottom = 10.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	panel.add_child(col)
	_build_masthead(col)
	_build_strip(col)
	_build_tiles(col)
	_build_pane(col)
	_sec_household(_sec_body["Household"])
	_sec_neighbors(_sec_body["Neighbors"])
	_sec_animals(_sec_body["Animals"])
	_sec_land(_sec_body["Land"])
	_sec_water(_sec_body["Water"])
	_sec_stores(_sec_body["Stores"])
	_sec_priorities(_sec_body["Household priorities"])
	_sec_work(_sec_body["Work"])
	_sec_build(_sec_body["Build"])
	_sec_projects(_sec_body["Projects"])
	_sec_journal(_sec_body["Journal"])
	_sec_game(_sec_body["Game"])
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	set_panel_collapsed(bool(cfg.get_value("panel", "_collapsed", false)), false)
	open_section(str(cfg.get_value("panel", "_open", "")), false)
	get_viewport().size_changed.connect(_fit_pane)


func _build_masthead(parent: Control) -> void:
	var mh := PanelContainer.new()
	mh.theme_type_variation = "Masthead"
	parent.add_child(mh)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	mh.add_child(v)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 12)
	_time_label = Label.new()
	_time_label.theme_type_variation = "Clock"
	_time_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top.add_child(_time_label)
	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 0)
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_date_label = Label.new()
	_date_label.theme_type_variation = "Date"
	dv.add_child(_date_label)
	_weather_label = Label.new()
	_weather_label.theme_type_variation = "Muted"
	_weather_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_weather_label.clip_text = true
	dv.add_child(_weather_label)
	top.add_child(dv)
	v.add_child(top)
	_creek_label = Label.new()
	_creek_label.theme_type_variation = "Muted"
	_creek_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_creek_label.custom_minimum_size = Vector2(PANEL_WIDTH - 30.0, 0)
	v.add_child(_creek_label)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var glyphs := ["pause", "slow", "play1", "play2", "play3"]
	for i in SPEED_LABELS.size():
		var b := _button("")
		b.theme_type_variation = "Seg"
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(46, 28)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Paused (Space)" if i == 0 else "%s: 1 game hour every %s s (key %d)" % [
			Simulation.SPEED_NAMES[i], Simulation.fmt(Simulation.SECONDS_PER_HOUR[i]), i]
		b.pressed.connect(sim.set_speed.bind(i))
		var g: Control = Glyph.make(glyphs[i], UiTheme.INK, 16)
		_center_in(g, b, 16.0)
		row.add_child(b)
		_speed_buttons.append(b)
		_speed_glyphs.append(g)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(4, 0)
	row.add_child(gap)
	_collapse_button = _button("Hide")
	_collapse_button.theme_type_variation = "Quiet"
	_collapse_button.custom_minimum_size = Vector2(54, 28)
	_collapse_button.pressed.connect(func(): set_panel_collapsed(not panel_collapsed))
	row.add_child(_collapse_button)
	v.add_child(row)


## Days of water, food, firewood and hay at a glance; click one to open Stores.
func _build_strip(parent: Control) -> void:
	_strip = PanelContainer.new()
	_strip.theme_type_variation = "Strip"
	parent.add_child(_strip)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	_strip.add_child(h)
	for r in GAUGES:
		var b := _button("")
		b.theme_type_variation = "Quiet"
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): open_section("Stores"))
		var inner := _fill_box(b, Vector4(5, 4, 5, 5))
		var top := HBoxContainer.new()
		top.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top.add_theme_constant_override("separation", 4)
		top.add_child(Glyph.make(RESOURCE_GLYPHS[r], UiTheme.RESOURCE_COLORS[r], 11))
		var name := Label.new()
		name.theme_type_variation = "Caps"
		name.text = GAUGE_NAMES[r]
		top.add_child(name)
		inner.add_child(top)
		var value := Label.new()
		value.theme_type_variation = "Value"
		inner.add_child(value)
		var bar := _bar()
		bar.custom_minimum_size = Vector2(0, 4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiTheme.bar_fill(bar, UiTheme.RESOURCE_COLORS[r])
		inner.add_child(bar)
		h.add_child(b)
		_gauges[r] = {"button": b, "value": value, "bar": bar}


func _build_tiles(parent: Control) -> void:
	var m := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 8)
	parent.add_child(m)
	_tiles_box = m
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	m.add_child(col)
	col.add_child(_make_tile(VALLEY))  # across the top: what the place has become
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 5)
	grid.add_theme_constant_override("v_separation", 5)
	col.add_child(grid)
	for s in SECTIONS:
		grid.add_child(_make_tile(s))


## A section's tile: its icon and name, and a word or two on how it stands.
func _make_tile(s: Array) -> Button:
	var title: String = s[0]
	var b := _button("")
	b.theme_type_variation = "Tile"
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(0, 46)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = "%s: click to open, click again to put it away" % s[1]
	var inner := _fill_box(b, Vector4(8, 6, 6, 5))
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_constant_override("separation", 6)
	var g: Control = Glyph.make(s[2], UiTheme.INK3, 13)
	top.add_child(g)
	var name := Label.new()
	name.theme_type_variation = "Caps"
	name.add_theme_font_size_override("font_size", 12)
	name.add_theme_color_override("font_color", UiTheme.INK2)
	name.text = str(s[1]).to_upper()
	top.add_child(name)
	inner.add_child(top)
	var summary := Label.new()
	summary.theme_type_variation = "Mono"
	summary.add_theme_font_size_override("font_size", 11)
	summary.add_theme_color_override("font_color", UiTheme.INK3)
	summary.clip_text = true
	summary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	inner.add_child(summary)
	if title == str(VALLEY[0]):
		b.tooltip_text = "The valley so far: what the valley's own record adds up to. Click to read it; the game waits while it's open."
		b.pressed.connect(func(): open_valley(not (_valley != null and _valley.visible)))
	else:
		b.pressed.connect(func(): open_section("" if _open_section == title else title))
	_sec_tile[title] = {"button": b, "glyph": g, "name": name, "summary": summary}
	return b


func _build_pane(parent: Control) -> void:
	_pane = PanelContainer.new()
	_pane.theme_type_variation = "Pane"
	parent.add_child(_pane)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	_pane.add_child(v)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	_pane_glyph = Glyph.make("dot", UiTheme.GOLD, 16)
	head.add_child(_pane_glyph)
	_pane_title = Label.new()
	_pane_title.theme_type_variation = "Title"
	head.add_child(_pane_title)
	_pane_note = Label.new()
	_pane_note.theme_type_variation = "Mono"
	_pane_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pane_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_pane_note.clip_text = true
	_pane_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(_pane_note)
	var fold := _button("")
	fold.theme_type_variation = "Quiet"
	fold.custom_minimum_size = Vector2(30, 26)
	fold.tooltip_text = "Put this section away"
	_center_in(Glyph.make("up", UiTheme.INK2, 16), fold, 16.0)
	fold.pressed.connect(func(): open_section(""))
	head.add_child(fold)
	v.add_child(head)
	v.add_child(HSeparator.new())
	_pane_scroll = ScrollContainer.new()
	_pane_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pane_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(_pane_scroll)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 10)  # room for the scroll bar
	_pane_scroll.add_child(margin)
	var holder := VBoxContainer.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(holder)
	for s in SECTIONS:
		var body := VBoxContainer.new()
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_theme_constant_override("separation", 6)
		body.visible = false
		holder.add_child(body)
		_sec_body[str(s[0])] = body


# --- The sections' contents --------------------------------------------------------

func _sec_household(box: VBoxContainer) -> void:
	_people_box = VBoxContainer.new()
	_people_box.add_theme_constant_override("separation", 1)
	box.add_child(_people_box)
	box.add_child(HSeparator.new())
	var mrow := HBoxContainer.new()
	var ml := _caps("Morale")
	ml.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mrow.add_child(ml)
	_wellbeing_label = Label.new()
	_wellbeing_label.theme_type_variation = "Mono"
	mrow.add_child(_wellbeing_label)
	box.add_child(mrow)
	_wellbeing_bar = _bar()
	UiTheme.bar_fill(_wellbeing_bar, UiTheme.GREEN)
	box.add_child(_wellbeing_bar)


func _sec_neighbors(box: VBoxContainer) -> void:
	_asking_box = VBoxContainer.new()
	_asking_box.add_theme_constant_override("separation", 3)
	box.add_child(_asking_box)
	_neighbors_box = VBoxContainer.new()
	_neighbors_box.add_theme_constant_override("separation", 5)
	box.add_child(_neighbors_box)


func _sec_animals(box: VBoxContainer) -> void:
	# The summer pasture on the high ground (step 53): where the herd is, whose turn it is, and ours up or home.
	_pasture_label = _wrapping_label(12)
	_pasture_label.theme_type_variation = "Muted"
	_pasture_label.visible = false
	box.add_child(_pasture_label)
	_pasture_button = _button("Put ours up with the herd")
	_pasture_button.visible = false
	_pasture_button.pressed.connect(func():
		sim.Pasture.set_ours(sim, str(sim.pasture.get("hales", "")) != "up")
		_refresh())
	box.add_child(_pasture_button)
	_animals_box = VBoxContainer.new()
	_animals_box.add_theme_constant_override("separation", 1)
	box.add_child(_animals_box)


func _sec_land(box: VBoxContainer) -> void:
	_land_label = _wrapping_label(12)
	_land_label.theme_type_variation = "Muted"
	box.add_child(_land_label)
	var land_row := HBoxContainer.new()
	_mark_button = _button("Mark the bounds")
	_mark_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mark_button.pressed.connect(func(): sim.request_marking())
	land_row.add_child(_mark_button)
	_redraw_button = _button("Redraw the claim")
	_redraw_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_redraw_button.tooltip_text = "Click one corner, then the opposite corner. Thumb wheel or Z / X turns it. Right-click or Esc cancels."
	_redraw_button.pressed.connect(func(): claim_edit_requested.emit())
	land_row.add_child(_redraw_button)
	box.add_child(land_row)
	var trade_land := _button("Trade land with a neighbor…")
	trade_land.tooltip_text = "Buy or sell a strip of a claim, or a right of way across one, for goods or work"
	trade_land.pressed.connect(_open_land_deal)
	box.add_child(trade_land)
	_bounds_check = CheckBox.new()
	_bounds_check.text = "Show the bounds on the ground"
	_bounds_check.focus_mode = Control.FOCUS_NONE
	_bounds_check.button_pressed = true
	_bounds_check.toggled.connect(func(on: bool): bounds_toggled.emit(on))
	box.add_child(_bounds_check)
	_sec_country(box)


## The country round the valley (step 61): a map at two scales, and what it shows in words. Under the claim's own
## lines and buttons, which are what the section is opened for most days.
func _sec_country(box: VBoxContainer) -> void:
	if sim.terrain == null or not sim.terrain.country_on:
		return
	box.add_child(_caps("The country"))
	var row := HBoxContainer.new()
	var group := ButtonGroup.new()
	_country_near = _button("Round the valley")
	_country_far = _button("To the river")
	for pair in [[_country_near, false], [_country_far, true]]:
		var b: Button = pair[0]
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		b.pressed.connect(func():
			_country_map.wide = bool(pair[1])
			_refresh_country())
		row.add_child(b)
	_country_near.set_pressed_no_signal(true)
	box.add_child(row)
	_country_map = CountryMap.new()
	_country_map.sim = sim
	box.add_child(_country_map)
	_country_label = _wrapping_label(12)
	_country_label.theme_type_variation = "Muted"
	box.add_child(_country_label)
	_sites_box = VBoxContainer.new()
	_sites_box.add_theme_constant_override("separation", 4)
	box.add_child(_sites_box)
	units_changed.connect(_refresh_country)


func _refresh_country() -> void:
	if _country_map == null:
		return
	var lines: Array = sim.Country.lines(sim, Units.is_metric())
	# By the map of the squares: what they are. By the map of the country: the creek, and the places beyond it.
	_country_label.text = str(lines[0]) if not _country_map.wide and not lines.is_empty() else "\n".join(PackedStringArray(lines.slice(1)))
	_country_map.queue_redraw()
	_refresh_sites()


## What the valley knows of the country (step 62): each place heard of, seen or measured, with who and when; then
## the four ways somebody can be sent to look for a day. Made again only when something in it has changed.
func _refresh_sites() -> void:
	if _sites_box == null:
		return
	var F = sim.Finding
	var task: Dictionary = F.look_task(sim)
	var sig := "%s|%s|%s|%s|%s|%s" % [JSON.stringify(sim.country_known.get("sites", {})).md5_text(), str(task.get("id", "")), str(task.get("person", "")),
		str(task.get("done", "")), F.surveyor_name(sim) + str(sim.country_known.get("measuring", {})), str(Units.is_metric()) + F.why_not_look(sim, "up")]
	var M = sim.Meadows
	if M.asked(sim):
		# (the meadows below, once there is something to say of them: what stands there changes by the day: step 63)
		var stake_t: Dictionary = M.stake_task(sim)
		sig += "|%s|%s|%s%s" % [JSON.stringify(sim.meadows).md5_text(), sim.clock.date_text(), str(stake_t.get("person", "")), str(stake_t.get("done", ""))]
	if sig == _sites_sig:
		return
	_sites_sig = sig
	for c in _sites_box.get_children():
		_sites_box.remove_child(c)
		c.queue_free()
	_sites_box.add_child(_caps("What is known of it"))
	var sum := _wrapping_label(12)
	sum.theme_type_variation = "Muted"
	sum.text = F.summary(sim)
	_sites_box.add_child(sum)
	var level_word := {"heard": "Heard of", "seen": "Seen", "measured": "Measured"}
	for e in F.entries(sim):
		var l := _wrapping_label(12)
		var body := "%s · %s\n%s" % [str(level_word.get(str(e["level"]), "")), (str(e["name"]) if str(e["level"]) != "heard" else str(e["where"])), str(e["text"])]
		for fl in e.get("figures", []):
			body += "\n" + str(fl)
		if str(e["level"]) != "heard":
			body += "\nIt could become: " + str(e["could"]).left(1).to_lower() + str(e["could"]).substr(1)
		l.text = Units.render(body)
		_sites_box.add_child(l)
		var by := _wrapping_label(11)
		by.theme_type_variation = "Muted"
		by.text = str(e["by"]).left(1).to_upper() + str(e["by"]).substr(1) + "."
		_sites_box.add_child(by)
		if str(e["level"]) == "seen" and F.surveyor_name(sim) != "":
			var why: String = F.why_not_measure(sim, str(e["id"]))
			var hours := int((F.R(sim).get("measure", {}) as Dictionary).get("hours", 8))
			var mb := _button("Ask %s to measure it" % F.surveyor_name(sim))
			mb.add_theme_font_size_override("font_size", 12)
			mb.disabled = why != ""
			mb.tooltip_text = why if why != "" else "A day of his work with chain and compass, tomorrow. The household owes his family %d hours of work for it.\nOnly a measured place has figures." % hours
			var id := str(e["id"])
			mb.pressed.connect(func(): F.ask_measure(sim, id))
			_sites_box.add_child(mb)
		if str(e["id"]) == M.site_id(sim) and str(e["level"]) != "heard":
			_meadows_lines(M)
	_sites_box.add_child(_caps("Send someone to look"))
	var how := _wrapping_label(12)
	how.theme_type_variation = "Muted"
	var hours_l := int((F.R(sim).get("look", {}) as Dictionary).get("hours", 10))
	how.text = "A grown member of the household, one way, for a whole day (%d hours): the work that day doesn't do. What is out there is only found by going, or by somebody happening on it." % hours_l
	_sites_box.add_child(how)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 4)
	for way in F.ways(sim):
		var w: Dictionary = F.ways(sim)[way]
		var label := str(w.get("label", way)).trim_prefix("into the ")
		var b := _button(label.left(1).to_upper() + label.substr(1))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 12)
		var why2: String = F.why_not_look(sim, str(way))
		b.disabled = why2 != ""
		b.tooltip_text = why2 if why2 != "" else "Send somebody %s for a day. Whoever is free first thing in the morning goes." % str(w.get("label", way))
		var way_id := str(way)
		b.pressed.connect(func(): F.send_look(sim, way_id))
		grid.add_child(b)
	_sites_box.add_child(grid)
	if not task.is_empty():
		var st := _wrapping_label(12)
		var label2 := str((F.ways(sim).get(str(task.get("way", "")), {}) as Dictionary).get("label", ""))
		var who: Dictionary = sim.find_person(str(task.get("person", "")))
		st.text = ("%s is gone %s for the day." % [Household.first_name(who), label2]) if not who.is_empty() else "Somebody goes %s as soon as a grown person has a whole day free: first thing in the morning." % label2
		_sites_box.add_child(st)
		if float(task.get("done", 0.0)) <= 0.0:
			var cb := _button("Call it off")
			cb.add_theme_font_size_override("font_size", 12)
			cb.pressed.connect(func(): F.cancel_look(sim))
			_sites_box.add_child(cb)


## Under the meadows below in the list of the country (step 63): whose they are and how that was settled, the
## summer's account, and, where they go to whoever stakes them, the household's own staking.
func _meadows_lines(M) -> void:
	for line in M.land_lines(sim):
		var l := _wrapping_label(12)
		l.text = Units.render(str(line))
		_sites_box.add_child(l)
	if M.holding(sim) != "stake":
		return
	var t: Dictionary = M.stake_task(sim)
	var why: String = M.why_not_stake(sim)
	if t.is_empty() and M.unstaked_m2(sim) > 0.0:
		var sb := _button("Stake a piece for the household")
		sb.add_theme_font_size_override("font_size", 12)
		sb.disabled = why != ""
		sb.tooltip_text = why if why != "" else Units.render("A grown member of the household goes down for the day and marks about %s: the work that day doesn't do. Whoever marks a piece holds it." % sim.tok("land", minf(M.piece_m2(sim), M.unstaked_m2(sim))))
		sb.pressed.connect(func(): M.send_stake(sim))
		_sites_box.add_child(sb)
	elif not t.is_empty():
		var st := _wrapping_label(12)
		var who: Dictionary = sim.find_person(str(t.get("person", "")))
		st.text = ("%s is gone down to the meadows for the day, to stake a piece." % Household.first_name(who)) if not who.is_empty() else "Somebody goes down to stake a piece as soon as a grown person has a whole day free: first thing in the morning."
		_sites_box.add_child(st)
		if float(t.get("done", 0.0)) <= 0.0:
			var cb := _button("Call off the staking")
			cb.add_theme_font_size_override("font_size", 12)
			cb.pressed.connect(func(): M.cancel_stake(sim))
			_sites_box.add_child(cb)


func _sec_water(box: VBoxContainer) -> void:
	_water_label = _wrapping_label(13)
	box.add_child(_water_label)


## One block per store: its name and how much, a bar in its colour, and what it's for underneath.
func _sec_stores(box: VBoxContainer) -> void:
	for r in Simulation.RESOURCES:
		var blk := VBoxContainer.new()
		blk.add_theme_constant_override("separation", 2)
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 6)
		top.add_child(Glyph.make(RESOURCE_GLYPHS.get(r, "dot"), UiTheme.RESOURCE_COLORS.get(r, UiTheme.INK), 13))
		top.add_child(_caps(str(r)))
		var value := Label.new()
		value.theme_type_variation = "Mono"
		value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(value)
		blk.add_child(top)
		var bar := _bar()
		UiTheme.bar_fill(bar, UiTheme.RESOURCE_COLORS.get(r, UiTheme.GOLD))
		blk.add_child(bar)
		var l := _wrapping_label(12)
		l.theme_type_variation = "Muted"
		blk.add_child(l)
		box.add_child(blk)
		_stock_labels[r] = l
		_stock_values[r] = value
		_stock_bars[r] = bar
	box.add_child(HSeparator.new())
	# Money from hay sold on the road (step 35), and the price the Hales ask.
	_money_label = _wrapping_label(12)
	_money_label.theme_type_variation = "Muted"
	box.add_child(_money_label)
	_money_row = HBoxContainer.new()
	var ml := _caps("Hay to travellers")
	_money_row.add_child(ml)
	var mg := ButtonGroup.new()
	for choice in [["fair", "Going rate"], ["dear", "Dear"], ["no", "Don't sell"]]:
		var mb := _button(choice[1])
		mb.toggle_mode = true
		mb.button_group = mg
		mb.add_theme_font_size_override("font_size", 12)
		mb.pressed.connect(func(): sim.Money.set_policy(sim, choice[0]))
		_money_row.add_child(mb)
		_money_buttons[choice[0]] = mb
	box.add_child(_money_row)
	_trade_button = _button("Trade at Reed's…")
	_trade_button.tooltip_text = "Jonas Reed buys hay, food and firewood for coin, and sells flour and salt (and tools, once he has his store)."
	_trade_button.pressed.connect(_open_trade)
	_trade_button.visible = false
	box.add_child(_trade_button)


func _sec_priorities(box: VBoxContainer) -> void:
	box.add_child(_note("Standing orders: what the household keeps on hand by itself. − and + change how much."))
	for r in Simulation.RESOURCES:
		if r == "stone" or r == "salt":
			continue
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var check := CheckBox.new()
		check.text = r.capitalize()
		check.focus_mode = Control.FOCUS_NONE
		check.custom_minimum_size = Vector2(96, 0)
		check.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		check.tooltip_text = "Let the household keep %s stocked on its own" % r
		check.toggled.connect(func(on: bool):
			var p: Dictionary = sim.priorities.get(r, {})
			sim.set_priority(r, on, float(p.get("days", 2))))
		row.add_child(check)
		_priority_checks[r] = check
		var less := _button("−")
		less.custom_minimum_size = Vector2(26, 0)
		less.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		less.tooltip_text = "Keep less on hand"
		less.pressed.connect(func(): sim.step_priority_days(r, -1))
		row.add_child(less)
		var more := _button("+")
		more.custom_minimum_size = Vector2(26, 0)
		more.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		more.tooltip_text = "Keep more on hand"
		more.pressed.connect(func(): sim.step_priority_days(r, 1))
		row.add_child(more)
		var l := Label.new()
		l.theme_type_variation = "Muted"
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if r == "hay":
			# The hay line carries the most (the winter, the room, what's spare to trade): let it wrap.
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(150, 0)
		else:
			l.clip_text = true
			l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		row.add_child(l)
		_priority_labels[r] = l
		box.add_child(row)
	box.add_child(HSeparator.new())
	_garden_check = CheckBox.new()
	_garden_check.text = "Garden (sow, weed, harvest)"
	_garden_check.focus_mode = Control.FOCUS_NONE
	_garden_check.tooltip_text = "Let the household work the garden beds on its own (click a garden to plan its beds)"
	_garden_check.toggled.connect(func(on: bool): sim.set_priority("garden", on, 0))
	box.add_child(_garden_check)
	for pr in [["animals", "Animals (milk, feed, eggs)", "Let the household milk and tend the animals every day"],
			["butchering", "Butcher fattened pigs when cold", "From mid-November, on a cold day, butcher pigs being fattened and salt the pork"]]:
		var key: String = pr[0]
		var cb := CheckBox.new()
		cb.text = pr[1]
		cb.focus_mode = Control.FOCUS_NONE
		cb.tooltip_text = pr[2]
		cb.toggled.connect(func(on: bool): sim.set_priority(key, on, 0))
		box.add_child(cb)
		_animal_checks[key] = cb


func _sec_work(box: VBoxContainer) -> void:
	_labor_label = _wrapping_label(13)
	box.add_child(_labor_label)
	box.add_child(_caps("Ask for an extra trip"))
	for id in sim.actions().keys():
		if sim.actions()[id].get("manual", true) == false:
			continue
		var b := _row_button("Button")
		b.pressed.connect(func(): sim.perform(id))
		box.add_child(b)
		_action_buttons[id] = b
	box.add_child(_caps("Waiting and under way"))
	_queue_label = _wrapping_label(12)
	_queue_label.theme_type_variation = "Muted"
	box.add_child(_queue_label)
	# Trips asked for and not started can be taken back (step 45: seven forage trips waited while the water ran out).
	_drop_asked = _button("")
	_drop_asked.pressed.connect(func(): sim.clear_waiting_asked())
	box.add_child(_drop_asked)


func _sec_build(box: VBoxContainer) -> void:
	box.add_child(_note("Choose one, then where it goes. The household builds it around the day's needs."))
	for type_id in sim.structure_types:
		var t: Dictionary = sim.structure_types[type_id]
		if bool(t.get("others_only", false)):
			continue  # Reed's post and store, the schoolhouse: built by others, not from this list
		var b := _row_button("Button", true)
		var cost := "%s h of work" % Simulation.fmt(float(t.get("labor_hours", 0)))
		var logs := float(t.get("timber_logs", 0))
		if logs > 0.0:
			var trees := ceili(logs / maxf(sim.expected_amount("fell_timber"), 1.0))
			cost += " · %s logs (%d tree%s)" % [Simulation.fmt(logs), trees, "" if trees == 1 else "s"]
		if float(t.get("stone_kg", 0)) > 0.0:
			cost += " · %s stone" % Units.q("kg", float(t["stone_kg"]))
		_set_row(b, str(t["label"]), cost)
		var where := "It goes at the house." if str(t.get("attach", "")) == "home" else "Click, then choose where it goes."
		b.tooltip_text = "%s\n%s" % [Units.render(str(t.get("description", ""))), where]
		b.set_meta("tip", b.tooltip_text)
		b.pressed.connect(func(): build_requested.emit(type_id))
		box.add_child(b)
		_build_buttons[type_id] = b
	# Paths, lanes and trails, plotted point by point (step 47).
	box.add_child(_caps("Paths, lanes and trails"))
	box.add_child(_note("Choose one, then click its line on the ground, point by point; click the last point again to finish."))
	for kind_id in sim.Ways.order():
		var k: Dictionary = sim.Ways.kind(kind_id)
		var wb := _row_button("Button", true)
		wb.pressed.connect(func(): way_requested.emit(kind_id))
		box.add_child(wb)
		_way_buttons[kind_id] = wb
	_refresh_way_buttons()


## The queue of everything staked out and not yet built.
func _sec_projects(box: VBoxContainer) -> void:
	_projects_note = _wrapping_label(12)
	_projects_note.theme_type_variation = "Muted"
	box.add_child(_projects_note)
	_construction_box = VBoxContainer.new()
	_construction_box.add_theme_constant_override("separation", 5)
	box.add_child(_construction_box)


func _sec_journal(box: VBoxContainer) -> void:
	_routine_check = CheckBox.new()
	_routine_check.text = "Show routine trips (water, food, firewood brought back)"
	_routine_check.focus_mode = Control.FOCUS_NONE
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	_routine_check.button_pressed = bool(cfg.get_value("panel", "_routine", false))
	_routine_check.toggled.connect(func(on: bool):
		var c := ConfigFile.new()
		c.load(Units.SETTINGS_PATH)
		c.set_value("panel", "_routine", on)
		c.save(Units.SETTINGS_PATH)
		_refresh())
	box.add_child(_routine_check)
	_log_label = RichTextLabel.new()
	_log_label.bbcode_enabled = true
	_log_label.fit_content = true
	_log_label.scroll_active = false
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.custom_minimum_size = Vector2(290, 0)
	_log_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_log_label)


func _sec_game(box: VBoxContainer) -> void:
	_unit_buttons = []
	# The way this game is being played, where it has a goal (step 58): what it is to come through, and how it stands.
	_way_caps = _caps("This game")
	box.add_child(_way_caps)
	_way_label = _wrapping_label(12)
	_way_label.theme_type_variation = "Muted"
	box.add_child(_way_label)
	box.add_child(_caps("Units"))
	var units_row := HBoxContainer.new()
	var units_group := ButtonGroup.new()
	for choice in [["us", "°F · lb · gal · yd"], ["metric", "°C · kg · L · m"]]:
		var ub := _button(choice[1])
		ub.toggle_mode = true
		ub.button_group = units_group
		ub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ub.add_theme_font_size_override("font_size", 12)
		ub.set_pressed_no_signal(Units.system == choice[0])
		ub.pressed.connect(func():
			Units.set_system(choice[0])
			_refresh_way_buttons()
			_refresh()
			units_changed.emit())
		units_row.add_child(ub)
		_unit_buttons.append([choice[0], ub])
	box.add_child(units_row)
	_sec_view(box)
	box.add_child(_caps("Saves"))
	var save_row := HBoxContainer.new()
	var save_b := _button("Save")
	save_b.tooltip_text = "Save the game you're playing (it also saves itself each dawn and when you close it)"
	save_b.pressed.connect(func(): sim.save_game())
	var states_b := _button("Saves…")
	states_b.tooltip_text = "Save this moment under a name, or go back to an earlier one"
	states_b.pressed.connect(_open_states)
	_new_button = _button("New world")
	var menu_b := _button("Menu")
	menu_b.tooltip_text = "The title screen: continue, a new game, the saved ones (Esc)"
	menu_b.pressed.connect(func(): menu_requested.emit())
	for b in [save_b, states_b, _new_button, menu_b]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_row.add_child(b)
	_new_button.pressed.connect(_on_new_world)
	box.add_child(save_row)
	_sec_sickness(box)
	box.add_child(_caps("The director"))
	_director_label = _wrapping_label(12)
	_director_label.theme_type_variation = "Muted"
	box.add_child(_director_label)
	if link != null:
		_sec_link(box)
	box.add_child(_caps("Controls"))
	var keys := _wrapping_label(12)
	keys.theme_type_variation = "Muted"
	keys.text = CONTROLS_TEXT
	box.add_child(keys)


## The land round the valley (step 61): drawn or not, and a way to measure what drawing it costs on this machine.
func _sec_view(box: VBoxContainer) -> void:
	if sim.terrain == null or not sim.terrain.country_on:
		return
	box.add_child(_caps("The view"))
	_country_check = CheckBox.new()
	_country_check.text = "Draw the land round the valley"
	_country_check.tooltip_text = "On: the eight squares round the valley are drawn, and the view can draw back and move out over them.\nOff: the view keeps to the valley, as it did before."
	_country_check.focus_mode = Control.FOCUS_NONE
	_country_check.add_theme_font_size_override("font_size", 12)
	var cfg := ConfigFile.new()
	var on := true
	if cfg.load(Units.SETTINGS_PATH) == OK:
		on = bool(cfg.get_value("display", "country", true))
	_country_check.set_pressed_no_signal(on)
	_country_check.toggled.connect(func(pressed: bool): country_toggled.emit(pressed))
	box.add_child(_country_check)
	_measure_button = _button("Measure the drawing")
	_measure_button.tooltip_text = "Six seconds, from where you are looking now: three with the land round the valley hidden and three with it drawn, the frame rate let run free. It says what the land costs on this machine."
	_measure_button.add_theme_font_size_override("font_size", 12)
	_measure_button.pressed.connect(func():
		_measure_button.disabled = true
		_measure_label.text = "Measuring: six seconds…"
		measure_requested.emit())
	box.add_child(_measure_button)
	_measure_label = _wrapping_label(12)
	_measure_label.theme_type_variation = "Muted"
	_measure_label.text = ""
	box.add_child(_measure_label)


## What main.gd measured (measure_drawing): so many frames a second without the land round the valley, and with it.
func show_drawing_measured(result: Dictionary) -> void:
	if _measure_label == null:
		return
	_measure_button.disabled = false
	var a: Dictionary = result.get("without", {})
	var b: Dictionary = result.get("with", {})
	var rate := func(fps: float) -> String: return str(roundi(fps)) if fps >= 20.0 else str(snappedf(fps, 0.1))
	_measure_label.text = "From this view: %s frames a second without it (%.1f ms a frame), %s with it (%.1f ms). It adds %.1f ms a frame: %s triangles and %d more draws." % [
		rate.call(float(a.get("fps", 0.0))), float(a.get("ms", 0.0)), rate.call(float(b.get("fps", 0.0))), float(b.get("ms", 0.0)), float(b.get("ms", 0.0)) - float(a.get("ms", 0.0)),
		_thousands(int(b.get("triangles", 0)) - int(a.get("triangles", 0))), int(b.get("draws", 0)) - int(a.get("draws", 0))]


func _thousands(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## The rule for sickness that passes from person to person (step 60; owner, 24 Dec: "We should probably make sickness a
## rule that can be turned on and off"): the switch, saved with the game; how it stands; and, while a sickness is abroad
## or in the valley, the household's door.
func _sec_sickness(box: VBoxContainer) -> void:
	box.add_child(_caps("Sickness"))
	_sick_on = CheckBox.new()
	_sick_on.text = "Sickness passes from person to person"
	_sick_on.tooltip_text = "On: the canker rash (scarlet fever) may come up the road, some winters, with people who stop here.\nOff: nobody takes a sickness from another. The flux still comes of bad water."
	_sick_on.focus_mode = Control.FOCUS_NONE
	_sick_on.add_theme_font_size_override("font_size", 12)
	_sick_on.set_pressed_no_signal(sim.Sickness.is_on(sim))
	_sick_on.toggled.connect(func(pressed: bool):
		var first: bool = pressed and not sim.sickness.has("luck")
		sim.Sickness.set_on(sim, pressed)
		if first:
			sim.Sickness.set_luck(sim, randi())  # this game's own luck with it, from here on (kept in the save)
		_refresh_game())
	box.add_child(_sick_on)
	_sick_label = _wrapping_label(12)
	_sick_label.theme_type_variation = "Muted"
	box.add_child(_sick_label)
	var row := HBoxContainer.new()
	_sick_door = _button("Keep to ourselves")
	_sick_door.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sick_door.add_theme_font_size_override("font_size", 12)
	_sick_door.pressed.connect(func():
		sim.Sickness.set_door(sim, not sim.Sickness.shut(sim))
		_refresh_game())
	row.add_child(_sick_door)
	_sick_try = _button("Let it go about below")
	_sick_try.tooltip_text = "For trying the rule: word comes up the road now that the canker rash is about in the towns below, as it does some winters by itself. Whether it comes into the valley is as it would be."
	_sick_try.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sick_try.add_theme_font_size_override("font_size", 12)
	_sick_try.pressed.connect(func():
		sim.Sickness.set_abroad(sim, "canker_rash", 120)
		_refresh_game())
	row.add_child(_sick_try)
	box.add_child(row)


## The experimental link to a language model (step 56): on or off, where Ollama is, which model, and what it last did.
func _sec_link(box: VBoxContainer) -> void:
	_link_on = CheckBox.new()
	_link_on.text = "Ask a language model (experimental)"
	_link_on.focus_mode = Control.FOCUS_NONE
	_link_on.add_theme_font_size_override("font_size", 12)
	_link_on.set_pressed_no_signal(bool(link.enabled))
	_link_on.toggled.connect(func(pressed: bool):
		_link_apply()
		link.set_enabled(pressed))
	box.add_child(_link_on)
	box.add_child(_note("Through Ollama on this computer. The model only chooses among the paths the rules have found, and puts one to the family in its own words. Its choice is saved with the game. With no answer, the rules choose."))
	var arow := HBoxContainer.new()
	_link_address = LineEdit.new()
	_link_address.text = str(link.address)
	_link_address.placeholder_text = "http://localhost:11434"
	_link_address.tooltip_text = "Where Ollama answers"
	_link_address.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link_address.add_theme_font_size_override("font_size", 12)
	_link_address.text_submitted.connect(func(_t: String):
		_link_apply()
		_link_address.release_focus())
	arow.add_child(_link_address)
	var find := _button("Find models")
	find.add_theme_font_size_override("font_size", 12)
	find.tooltip_text = "Ask Ollama which models it has: the test of the link"
	find.pressed.connect(func():
		_link_apply()
		link.find_models())
	arow.add_child(find)
	box.add_child(arow)
	var mrow := HBoxContainer.new()
	_link_model = LineEdit.new()
	_link_model.text = str(link.model)
	_link_model.placeholder_text = "the model's name, e.g. gemma3:4b"
	_link_model.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_link_model.add_theme_font_size_override("font_size", 12)
	_link_model.text_submitted.connect(func(_t: String):
		_link_apply()
		_link_model.release_focus())
	mrow.add_child(_link_model)
	var try_b := _button("Try it now")
	try_b.add_theme_font_size_override("font_size", 12)
	try_b.tooltip_text = "Ask the model what it would choose today, and apply it to nothing"
	try_b.pressed.connect(func():
		_link_apply()
		link.try_now())
	mrow.add_child(try_b)
	box.add_child(mrow)
	_link_models = OptionButton.new()
	_link_models.visible = false
	_link_models.focus_mode = Control.FOCUS_NONE
	_link_models.add_theme_font_size_override("font_size", 12)
	_link_models.item_selected.connect(func(i: int):
		if i > 0:
			_link_model.text = _link_models.get_item_text(i)
			_link_apply())
	box.add_child(_link_models)
	_link_status = _wrapping_label(12)
	_link_status.theme_type_variation = "Muted"
	box.add_child(_link_status)
	link.status_changed.connect(_on_link_status)
	_on_link_status()


## What is typed in the two boxes goes to the link (and to settings.cfg).
func _link_apply() -> void:
	if str(link.address) != _link_address.text.strip_edges():
		link.set_address(_link_address.text)
		_link_address.text = str(link.address)
	if str(link.model) != _link_model.text.strip_edges():
		link.set_model(_link_model.text)


func _on_link_status() -> void:
	if _link_status == null:
		return
	_link_on.set_pressed_no_signal(bool(link.enabled))
	var models: Array = link.models
	_link_models.visible = not models.is_empty()
	if not models.is_empty() and _link_models.item_count != models.size() + 1:
		_link_models.clear()
		_link_models.add_item("Choose one of its models…")
		for m in models:
			_link_models.add_item(str(m))
	var text := str(link.status)
	var trial: Dictionary = link.trial
	if str(trial.get("words", "")) != "":
		text += "\nIt would put it: “%s”" % sim.Director.plain(str(trial["words"]), 420)
	var st: Dictionary = sim.Director.advice_stats(sim)
	if int(st["asked"]) > 0:
		text += "\nSo far in this game: asked %d times; chose differently from the rules %d, the same %d; no usable answer %d; %.1f s on average." % [
			int(st["asked"]), int(st["taken"]), int(st["same"]), int(st["late"]) + int(st["invalid"]) + int(st["none"]), float(st["ms"]) / 1000.0]
	_link_status.text = text


## The director's hand (step 55): its last few looks, and what the household is bound to.
func _refresh_game() -> void:
	if _director_label == null:
		return
	var way_lines: Array = sim.Scenarios.lines(sim)
	_way_caps.visible = not way_lines.is_empty()
	_way_label.visible = not way_lines.is_empty()
	_way_label.text = Units.render(sim.our("\n".join(PackedStringArray(way_lines))))
	var looks: Array = sim.Director.lines(sim, 3)
	var text := "It looks once a week for a path to put to the household. Nothing has come forward yet."
	if not looks.is_empty():
		text = "\n".join(PackedStringArray(looks))
	var bound: Array = sim.Director.Openings.arrangement_lines(sim)
	if not bound.is_empty():
		text += "\n\n" + " ".join(PackedStringArray(bound))
	_director_label.text = Units.render(sim.our(text))
	if _sick_on != null:
		var S = sim.Sickness
		_sick_on.set_pressed_no_signal(S.is_on(sim))
		var sick_text: String = S.status(sim)
		var before: Array = S.past_lines(sim)
		for line in before.slice(0, 2):
			sick_text += "\nBefore: " + str(line)
		_sick_label.text = sim.our(sick_text)
		var about: bool = S.is_on(sim) and (not (sim.sickness.get("abroad", {}) as Dictionary).is_empty() or S._open_outbreak(sim))
		_sick_door.visible = about or S.shut(sim)
		_sick_door.text = "Open the door again" if S.shut(sim) else "Keep to ourselves"
		_sick_door.tooltip_text = sim.our("The Hales' children go to school and out again, the table is kept, work with the neighbours goes on.") if S.shut(sim) else sim.our("Until it has passed: the Hales' children stay from school, from the other children and from the wagons at the post; no travellers are fed at the table; work owed either way waits; nobody is sent to watch with a neighbour's sick.")
		_sick_try.visible = S.is_on(sim) and not about
	if link != null:
		_on_link_status()


# --- Opening and folding ---------------------------------------------------------------

## Opens one section (closing whichever was open), or none with "". Remembered between games.
func open_section(title: String, remember := true) -> void:
	if title != "" and not _sec_body.has(title):
		title = ""
	_open_section = title
	for t in _sec_body:
		var on: bool = t == title
		_sec_body[t].visible = on
		var tile: Dictionary = _sec_tile[t]
		tile["button"].set_pressed_no_signal(on)
		tile["glyph"].color = UiTheme.GOLD if on else UiTheme.INK3
		tile["name"].add_theme_color_override("font_color", UiTheme.GOLD if on else UiTheme.INK2)
	_pane.visible = title != "" and not panel_collapsed
	if title != "":
		for s in SECTIONS:
			if str(s[0]) == title:
				_pane_title.text = str(s[1]).to_upper()
				_pane_glyph.kind = str(s[2])
		_pane_scroll.scroll_vertical = 0
	if remember:
		var c := ConfigFile.new()
		c.load(Units.SETTINGS_PATH)
		c.set_value("panel", "_open", title)
		c.save(Units.SETTINGS_PATH)
	if sim.clock != null and _card != null:
		_refresh()
	_fit_pane.call_deferred()


## Folds the panel up to the masthead and the gauges (Tab), or opens it again. Remembered between games.
func set_panel_collapsed(on: bool, remember := true) -> void:
	panel_collapsed = on
	_tiles_box.visible = not on
	_pane.visible = not on and _open_section != ""
	_collapse_button.text = "Show" if on else "Hide"
	_collapse_button.tooltip_text = ("Open the panel again" if on else "Fold the panel up to see more of the valley") + " (Tab)"
	if remember:
		var c := ConfigFile.new()
		c.load(Units.SETTINGS_PATH)
		c.set_value("panel", "_collapsed", on)
		c.save(Units.SETTINGS_PATH)
	_fit_pane.call_deferred()


func toggle_panel() -> void:
	set_panel_collapsed(not panel_collapsed)


## Opens (folded = false) or puts away (true) a section by its title (used by the screenshot tool).
func fold_section(title: String, folded: bool) -> void:
	if folded:
		if _open_section == title:
			open_section("", false)
	else:
		open_section(title, false)


## The open section is as tall as what's in it, up to the bottom of the window; past that it scrolls.
func _fit_pane() -> void:
	if _pane == null:
		return
	_pane_scroll.custom_minimum_size.y = 0.0
	if _pane.visible and _open_section != "":
		var view_h: float = get_viewport().get_visible_rect().size.y
		var fixed: float = _panel.get_combined_minimum_size().y
		var room := maxf(90.0, view_h - 20.0 - fixed)
		var content: float = (_sec_body[_open_section] as Control).get_combined_minimum_size().y + 6.0
		_pane_scroll.custom_minimum_size.y = minf(content, room)
	_panel.size = Vector2(_panel.size.x, 0.0)


# --- Small builders --------------------------------------------------------------------

## A box filling a button (for a tile's or a gauge's own layout); clicks go through to the button.
func _fill_box(b: Control, pad: Vector4) -> VBoxContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", int(pad.x))
	m.add_theme_constant_override("margin_top", int(pad.y))
	m.add_theme_constant_override("margin_right", int(pad.z))
	m.add_theme_constant_override("margin_bottom", int(pad.w))
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	m.add_child(v)
	return v


## Puts a small drawn icon in the middle of a button.
func _center_in(g: Control, b: Control, px: float) -> void:
	g.anchor_left = 0.5
	g.anchor_right = 0.5
	g.anchor_top = 0.5
	g.anchor_bottom = 0.5
	g.offset_left = -px / 2.0
	g.offset_right = px / 2.0
	g.offset_top = -px / 2.0
	g.offset_bottom = px / 2.0
	b.add_child(g)


func _caps(text: String) -> Label:
	var l := Label.new()
	l.theme_type_variation = "Caps"
	l.text = text.to_upper()
	return l


func _note(text: String) -> Label:
	var l := _wrapping_label(11)
	l.theme_type_variation = "Faint"
	l.text = text
	return l


## A button laid out as a row: words on the left, a figure on the right (both set with _set_row); or, with
## two_lines, the figure underneath in small grey type (the Build list).
func _row_button(variation := "Row", two_lines := false) -> Button:
	var b := _button("")
	b.theme_type_variation = variation
	b.custom_minimum_size = Vector2(0, 40 if two_lines else 26)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", 8)
	m.add_theme_constant_override("margin_right", 8)
	b.add_child(m)
	if two_lines:
		var v := VBoxContainer.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 0)
		m.add_child(v)
		var top := Label.new()
		top.clip_text = true
		v.add_child(top)
		var under := Label.new()
		under.theme_type_variation = "Mono"
		under.add_theme_font_size_override("font_size", 11)
		under.add_theme_color_override("font_color", UiTheme.INK3)
		under.clip_text = true
		under.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(under)
		b.set_meta("left", top)
		b.set_meta("right", under)
		return b
	var h := HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 8)
	m.add_child(h)
	var left := Label.new()
	left.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	left.clip_text = true
	left.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(left)
	var right := Label.new()
	right.theme_type_variation = "Mono"
	right.add_theme_font_size_override("font_size", 11)
	right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right.clip_text = true
	right.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 1.15
	h.add_child(right)
	b.set_meta("left", left)
	b.set_meta("right", right)
	return b


func _set_row(b: Button, left: String, right: String, left_color := Color(0, 0, 0, 0)) -> void:
	var l: Label = b.get_meta("left")
	var r: Label = b.get_meta("right")
	l.text = left
	r.text = right
	if left_color.a > 0.0:
		l.add_theme_color_override("font_color", left_color)
	else:
		l.remove_theme_color_override("font_color")
	r.visible = right != ""


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.theme = _panel_theme()
	_card.theme_type_variation = "Dialog"
	_card.visible = false
	_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_card.offset_left = 10
	_card.offset_right = 330
	_card.offset_top = -470
	_card.offset_bottom = -10
	_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	add_child(_card)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_card.add_child(scroll)
	var box := _margin_box(scroll)

	var top := HBoxContainer.new()
	_card_name = Label.new()
	_card_name.theme_type_variation = "Name"
	_card_name.add_theme_font_size_override("font_size", 18)
	_card_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_card_name)
	var follow := _button("Follow")
	follow.tooltip_text = "Camera follows this person (move the camera to stop)"
	follow.pressed.connect(func(): follow_requested.emit(_card_id))
	top.add_child(follow)
	_card_follow = follow
	var close := _button("✕")
	close.pressed.connect(func():
		_card.visible = false
		_card_id = "")
	top.add_child(close)
	box.add_child(top)
	# At the top, so it's there without scrolling (step 33).
	_card_thatch = _button("Thatch the rick (a day's work)")
	_card_thatch.visible = false
	_card_thatch.pressed.connect(func():
		if sim.request_thatch(_card_id):
			_refresh_card())
	box.add_child(_card_thatch)
	# Lending a hand with a neighbour's building (step 46), at the top too.
	_card_help_box = VBoxContainer.new()
	_card_help_box.visible = false
	_card_help_box.add_theme_constant_override("separation", 4)
	_card_help_box.add_child(_caps("Lend a hand"))
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 4)
	for spec in [["A morning", 4.0], ["A day", 8.0], ["Two days", 16.0]]:
		var hb := _button("%s (%d h)" % [spec[0], int(spec[1])])
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var hours: float = spec[1]
		hb.pressed.connect(func():
			if sim.Exchange.volunteer(sim, _card_id, hours, _card_help_gift.button_pressed):
				_refresh())
		hrow.add_child(hb)
		_card_help_buttons.append(hb)
	_card_help_box.add_child(hrow)
	_card_help_gift = CheckBox.new()
	_card_help_gift.text = "As a gift: ask nothing back"
	_card_help_gift.focus_mode = Control.FOCUS_NONE
	_card_help_box.add_child(_card_help_gift)
	_card_help_note = _wrapping_label(12)
	_card_help_note.theme_type_variation = "Muted"
	_card_help_box.add_child(_card_help_note)
	box.add_child(_card_help_box)
	_card_way_stop = _button("Stop work here (what's cut stays)")
	_card_way_stop.visible = false
	_card_way_stop.pressed.connect(func():
		if _card_kind == "way":
			sim.Ways.call_off(sim, _card_id)
			_refresh())
	box.add_child(_card_way_stop)

	_card_info = Label.new()
	_card_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_info.custom_minimum_size = Vector2(280, 0)
	box.add_child(_card_info)
	_card_garden_box = VBoxContainer.new()
	_card_garden_box.visible = false
	box.add_child(_card_garden_box)
	_card_animal_box = HBoxContainer.new()
	_card_animal_box.visible = false
	for role in [["fattening", "Fatten"], ["keep", "Keep"], ["breeding", "Breed"]]:
		var rb := _button(role[1])
		rb.toggle_mode = true
		rb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rb.set_meta("role", role[0])
		rb.tooltip_text = {"fattening": "Fatten for the winter: butchered when the cold comes",
			"keep": "Keep: not butchered", "breeding": "Keep for breeding (a sow farrows each spring)"}[role[0]]
		rb.pressed.connect(func(): sim.set_animal_role(_card_id, role[0]))
		_card_animal_box.add_child(rb)
	box.add_child(_card_animal_box)
	_card_move = _button("Move the household here")
	_card_move.visible = false
	_card_move.pressed.connect(func():
		if sim.move_home(_card_id):
			_refresh())
	box.add_child(_card_move)

	for key in ["health", "hydration", "nourishment"]:
		var l := Label.new()
		l.theme_type_variation = "Muted"
		box.add_child(l)
		_card_bar_labels[key] = l
		var bar := _bar()
		UiTheme.bar_fill(bar, {"health": UiTheme.GREEN, "hydration": UiTheme.CYAN, "nourishment": UiTheme.WHEAT}[key])
		box.add_child(bar)
		_card_bars[key] = bar

	_card_skills_heading = _heading("Skills")
	box.add_child(_card_skills_heading)
	_card_skills = Label.new()
	box.add_child(_card_skills)
	_card_life_heading = _heading("Life")
	box.add_child(_card_life_heading)
	_card_history = Label.new()
	_card_history.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_history.custom_minimum_size = Vector2(280, 0)
	_card_history.theme_type_variation = "Muted"
	box.add_child(_card_history)


func _margin_box(parent: Control) -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	parent.add_child(margin)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 4)
	margin.add_child(box)
	return box


func _rebuild_people_list() -> void:
	for child in _people_box.get_children():
		_people_box.remove_child(child)
		child.queue_free()
	_people_buttons.clear()
	if sim.household == null:
		return
	for m in sim.household.members:
		var id := str(m["id"])
		var b := _row_button("Row", true)
		b.tooltip_text = "Show %s" % m.get("name", "?")
		b.pressed.connect(show_person.bind(id))
		_people_box.add_child(b)
		_people_buttons[id] = b
	if _card_id != "" and _card_kind == "person" and sim.find_person(_card_id).is_empty():
		_card.visible = false
		_card_id = ""


## A label that wraps to the panel's width instead of pushing it wider.
func _wrapping_label(font_size: int) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(290, 0)
	l.add_theme_font_size_override("font_size", font_size)
	return l


func _button(text: String) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE  # keep Space / number keys for the game
	return b


func _bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 6)
	bar.max_value = 100.0
	return bar


## Small capitals over a block (SKILLS, LIFE on a card).
func _heading(text: String) -> Label:
	var l := _caps(text)
	l.add_theme_color_override("font_color", UiTheme.GOLD.darkened(0.1))
	return l


func _on_new_world() -> void:
	if not _new_armed:
		_new_armed = true
		_new_button.text = "Sure? Click again"
		get_tree().create_timer(3.0).timeout.connect(func():
			_new_armed = false
			_new_button.text = "New world")
		return
	_new_armed = false
	_new_button.text = "New world"
	start_new_world()


## A new world, the game that was being played kept first among the saves. way_id: which way to play
## (data/rules/scenarios.json; "" is the valley from 1824).
func start_new_world(way_id := "") -> void:
	sim.save_state("Before a new world", "before")
	sim.new_world(way_id)
	# A game a person starts has its own luck with sickness (step 60): when it is abroad and who takes it differ from
	# game to game, where an unattended run, started without this, plays the same every time.
	sim.Sickness.set_luck(sim, randi())
	sim.save_game(true)


# --- Refresh ---------------------------------------------------------------

func _refresh() -> void:
	if sim.clock == null:
		return
	_stale = false
	_refresh_wait = REFRESH_EVERY
	_refresh_masthead()
	_refresh_gauges()
	_refresh_summaries()
	# Only the open section is written out: the others are folded away, and are brought up to date when opened.
	var open := "" if panel_collapsed else _open_section
	match open:
		"Household":
			_refresh_household()
		"Neighbors":
			_refresh_neighbors()
		"Animals":
			_refresh_animals()
		"Land":
			_refresh_land()
		"Water":
			_refresh_water()
		"Stores":
			_refresh_stores()
		"Household priorities":
			_refresh_priorities()
		"Work":
			_refresh_work()
		"Build":
			_refresh_build()
		"Projects":
			_refresh_construction()
		"Journal":
			_refresh_journal()
		"Game":
			_refresh_game()
	if open != "":
		_pane_note.text = str(_sec_tile[open]["summary"].text)
		_fit_pane.call_deferred()
	_refresh_card()


func _refresh_masthead() -> void:
	var c := sim.clock
	_time_label.text = c.time_text()
	_date_label.text = c.date_text()
	var wx := Units.render(sim.weather_text())
	var w := c.season().capitalize() + (("  ·  " + wx) if wx != "" else "")
	if c.hour < 6 or c.hour >= 20:
		w += "  ·  " + Clock.moon_phase_name(c.moon_phase())
	_weather_label.text = w
	_weather_label.tooltip_text = w
	var ck := Units.render(sim.creek_text())
	if sim.snow_cm() >= 1.0:
		ck = ("Snow on the ground: %s" % Units.q("cm", sim.snow_cm())) + (("\n" + ck) if ck != "" else "")
	_creek_label.text = ck
	_creek_label.visible = ck != ""
	for i in _speed_buttons.size():
		var on: bool = sim.speed == i
		_speed_buttons[i].button_pressed = on
		_speed_glyphs[i].color = UiTheme.PANEL if on else UiTheme.INK


## The gauges: days of each store at today's rate (the amount, when nothing is being used), coloured by how it
## stands against what the household aims to keep.
func _refresh_gauges() -> void:
	for r in GAUGES:
		var g: Dictionary = _gauges[r]
		var have := float(sim.stock[r])
		var cap := sim.capacity(r)
		var days := sim.gauge_days(r)  # firewood at the winter burn (step 48)
		var unit: String = Simulation.UNITS[r]
		var p: Dictionary = sim.priorities.get(r, {})
		var target := float(p.get("days", 0)) if bool(p.get("enabled", false)) else 0.0
		var col := UiTheme.level_color(r, days, minf(target, 30.0))
		var text := ""
		if have < 0.5:
			text = "empty"
			col = UiTheme.RED
		elif is_inf(days):
			text = Units.q(unit, have)
			col = UiTheme.RESOURCE_COLORS[r]
		else:
			text = ("%.1f d" % days) if days < 10.0 else ("%d d" % roundi(days))
		g["value"].text = text
		g["value"].add_theme_color_override("font_color", col)
		g["bar"].value = 100.0 * have / cap if cap > 0.0 else 0.0
		g["button"].tooltip_text = "%s: %s of %s%s. Click for Stores." % [r.capitalize(), Units.q(unit, have), Units.q(unit, cap),
			"" if is_inf(days) else ", about %s days at today's use" % Simulation.fmt(days)]


## A word or two on each tile, so a folded section still says how it stands.
func _refresh_summaries() -> void:
	var hh := sim.household
	var living := hh.living()
	var unwell := living.filter(func(m): return m["condition"] != "well")
	var t := "%d well" % living.size()
	if living.is_empty():
		t = "none living"
	elif unwell.size() == 1:
		t = "%s %s" % [Household.first_name(unwell[0]), str(CONDITION_TEXT.get(unwell[0]["condition"], "")).to_lower()]
	elif unwell.size() > 1:
		t = "%d unwell" % unwell.size()
	_summary("Household", t, UiTheme.AMBER if not unwell.is_empty() else UiTheme.INK3)
	var here := sim.neighbors.filter(func(n): return not n.has("left"))
	var asking := sim.requests.filter(func(r): return str(r.get("status", "")) == "pending").size()
	_summary("Neighbors", ("%d household%s" % [here.size(), "" if here.size() == 1 else "s"]) if not here.is_empty() else "none yet",
		UiTheme.INK3)
	var counts := {}
	for a in sim.living_animals():
		counts[str(a["species"])] = int(counts.get(str(a["species"]), 0)) + 1
	var parts: Array = []
	for sp in [["cow", "cow", "cows"], ["pig", "pig", "pigs"], ["chicken", "hen", "hens"]]:
		var n := int(counts.get(sp[0], 0))
		if n > 0:
			parts.append("%d %s" % [n, sp[1] if n == 1 else sp[2]])
	_summary("Animals", " · ".join(PackedStringArray(parts.slice(0, 2))) if not parts.is_empty() else "none", UiTheme.INK3)
	var claim := sim.my_claim()
	if claim.is_empty():
		_summary("Land", "no claim", UiTheme.INK3)
	elif str(claim.get("status", "")) != "marked":
		_summary("Land", "not marked", UiTheme.AMBER)
	else:
		_summary("Land", Units.q("land", sim.claim_area_m2(claim)), UiTheme.INK3)
	var wr := sim.water_report()
	var drink := sim.water_level_label(float(wr["drinking"]))
	_summary("Water", drink, UiTheme.GREEN if drink == "clean" else (UiTheme.AMBER if drink == "slightly fouled" else UiTheme.RED))
	var low := ""
	var low_days := INF
	for r in ["water", "food", "firewood"]:
		var d := sim.days_of_supply(r)
		if d < _low_mark(r) and d < low_days:
			low_days = d
			low = r
	if low != "":
		_summary("Stores", "%s %.1f d" % [GAUGE_NAMES[low].to_lower(), low_days], UiTheme.RED if low_days < 1.0 else UiTheme.AMBER)
	elif float(sim.stock.get("salt", 0.0)) < 1.0:
		_summary("Stores", "no salt", UiTheme.INK3)
	else:
		_summary("Stores", "stocked", UiTheme.INK3)
	var orders := 0
	for k in sim.priorities:
		if bool(sim.priorities[k].get("enabled", false)):
			orders += 1
	_summary("Household priorities", "%d on" % orders, UiTheme.INK3)
	_summary("Work", "%s of %s h left" % [Simulation.fmt(hh.labor_left(sim.clock, sim.rules)), Simulation.fmt(hh.labor_capacity(sim.clock, sim.rules))], UiTheme.INK3)
	_refresh_build()
	_summary("Build", "%d to choose" % _build_buttons.keys().filter(func(k): return _build_buttons[k].visible and not _build_buttons[k].disabled).size(), UiTheme.INK3)
	var sites: Array = sim.projects()
	var aside := sites.filter(func(b): return bool(b.get("suspended", false))).size()
	var paths_going := sim.ways.filter(func(w): return str(w.get("status", "")) != "complete").size()
	var staked_n: int = sites.size() + paths_going
	_summary("Projects", "none" if staked_n == 0 else ("%d staked%s" % [staked_n, (", %d aside" % aside) if aside > 0 else ""]), UiTheme.INK3)
	var last := str(sim.log_lines[sim.log_lines.size() - 1]) if not sim.log_lines.is_empty() else ""
	_summary("Journal", last.get_slice(" · ", 0) if last != "" else "empty", UiTheme.INK3)
	# The Game tile says how a way to play with a goal stands; else the units, as it did.
	var way_state := str(sim.scenario.get("state", ""))
	if way_state == "running":
		var to_go: int = int(sim.scenario.get("goal_day", 0)) - sim.Scenarios.today(sim)
		_summary("Game", "%d day%s to go" % [to_go, "" if to_go == 1 else "s"], UiTheme.GOLD)
	elif way_state in ["came_through", "in_part", "lost"]:
		_summary("Game", {"came_through": "came through", "in_part": "through in part", "lost": "not come through"}[way_state],
			UiTheme.GREEN if way_state == "came_through" else (UiTheme.AMBER if way_state == "in_part" else UiTheme.RED))
	else:
		_summary("Game", "US units" if Units.system == "us" else "metric", UiTheme.INK3)
	# The valley's tile: read from the record once a game day (and when the households change), not every refresh.
	var vk := "%s|%d|%s" % [sim.clock.date_text(), sim.neighbors.size(), sim.household.plural()]
	if vk != _valley_word_key:
		_valley_word_key = vk
		_valley_word = Traits.summary(sim)
	_summary(VALLEY[0], _valley_word, UiTheme.INK3)
	if asking > 0:
		_summary("Neighbors", "%d asking" % asking, UiTheme.GOLD)


## Days of a store below which it's flagged: under a day, or under half of what the household aims to keep.
func _low_mark(r: String) -> float:
	var p: Dictionary = sim.priorities.get(r, {})
	var target := minf(float(p.get("days", 0)), 30.0) if bool(p.get("enabled", false)) else 0.0
	# No more than the store holds (30 days of water asked for, 4 days' room in the barrels: not "low" at 4).
	var use := sim.daily_use(r)
	if use > 0.0:
		target = minf(target, sim.capacity(r) / use)
	return maxf(1.0, 0.5 * target)


func _summary(title: String, text: String, color: Color) -> void:
	var l: Label = _sec_tile[title]["summary"]
	l.text = text
	l.add_theme_color_override("font_color", color)


func _refresh_household() -> void:
	var hh := sim.household
	for m in hh.members:
		var b: Button = _people_buttons.get(str(m["id"]))
		if b:
			var alive := Household.is_alive(m)
			var head := ("%s, %d" % [m["name"], Household.age_of(m, sim.clock)]) if alive else ("✝ %s" % m["name"])
			var doing := str(m.get("activity", ""))
			var col := Color(0, 0, 0, 0)
			if alive and m["condition"] != "well":
				doing = "%s · %s" % [CONDITION_TEXT.get(m["condition"], ""), doing]
				col = UiTheme.AMBER
			elif not alive:
				col = UiTheme.INK3
			_set_row(b, head, doing, col)
			b.tooltip_text = "Show %s: %s" % [m.get("name", "?"), sim.person_summary(m)]
	_wellbeing_label.text = "%d / 100" % roundi(hh.wellbeing)
	_wellbeing_bar.value = hh.wellbeing


func _refresh_stores() -> void:
	for r in Simulation.RESOURCES:
		var have := float(sim.stock[r])
		var cap := sim.capacity(r)
		var unit: String = Simulation.UNITS[r]
		var days := sim.gauge_days(r)
		var detail := "uses %s a day" % Units.q(unit, sim.daily_use(r))
		if r == "firewood":
			# Days at the winter burn, whatever the season (step 48).
			detail = "burns %s a day now, %s on a winter day: days are at the winter burn" % [Units.q(unit, sim.daily_use(r)), Units.q(unit, sim.winter_firewood_use())]
		if r == "food" or r == "water":
			# Who it goes to: the animals can eat and drink more than the family (step 45).
			var family := sim.family_use(r)
			var animals := sim.daily_use(r) - family
			if animals >= 0.05:
				detail = "uses %s a day: the family %s, the animals %s" % [Units.q(unit, sim.daily_use(r)), Units.q(unit, family), Units.q(unit, animals)]
			if r == "food" and sim.pigs_out and (sim.is_housed("pig") or sim.is_housed("chickens")):
				detail += " · the pigs turned out to root, the hens unfed"
		if r == "stone":
			detail = "a heap by the house, for building"
		if r == "hay":
			var hs: Dictionary = sim.hay_split()
			var where := "in the barn loft" if sim.building_effect("hay_under_roof") > 0.0 else "stacked by the house"
			if float(hs["rick_capacity"]) > 0.0:
				if float(hs["ricks"]) > 0.0:
					where += ", %s in the ricks" % Units.q("kg", float(hs["ricks"]))
					if float(hs["ricks_plain"]) > 0.0:
						where += " (%s in ricks not thatched: thatch them to keep it better)" % Units.q("kg", float(hs["ricks_plain"]))
				else:
					# Hay goes under the roof first (it keeps better there); the ricks take what's over.
					var first := "loft" if float(hs["roof_capacity"]) > 0.0 else "stack by the house"
					var left := (float(hs["roof_capacity"]) - float(hs["roof"])) if float(hs["roof_capacity"]) > 0.0 else (float(hs["stack_capacity"]) - float(hs["stack"]))
					where += "; the ricks stand empty until the %s is full (%s more)" % [first, Units.q("kg", maxf(left, 0.0))]
			detail = ("%s · %s" % [detail, where]) if sim.daily_use("hay") > 0.0 else "%s · %s %s" % [where, "the cow is" if sim.cows_word() == "the cow" else "the cows are",
				sim.Pasture.where_now(sim) if sim.Pasture.ours_up(sim) else "out at pasture"]
			var ho: Dictionary = sim.hay_outlook()
			if not ho.is_empty():
				detail += (" · won't last the winter: %d days short" % int(ho["short_days"])) if int(ho["short_days"]) > 0 else " · enough to the spring grass"
			if sim.Grass.growth(sim) > 0.0:
				# What the land around the house still has standing (step 49).
				var gr: Dictionary = sim.Grass.in_reach(sim, sim.household.id, sim.hay_home())
				detail += " · grass in reach of the house: about %s standing; %s made from it this year" % [Units.q("kg", snappedf(float(gr["standing"]), 50.0)), Units.q("kg", snappedf(sim.Grass.made(sim, sim.household.id), 10.0))]
		if r == "salt":
			detail = "for curing meat (%s per %s)" % [Units.q("kg", 1.0), Units.q("kg", 10.0)]
		if r == "water" and sim.rain_caught_today >= 1.0:
			detail += " · rain barrel caught %s today" % Units.q("L", sim.rain_caught_today)
		if r == "food" and have > 0.5:
			detail = "%s\n%s · spoiling about %s a day" % [detail, Units.render(sim.food_breakdown()), Units.q("kg", sim.spoilage_per_day())]
			detail += "\nscraps for the pigs %s · compost heap %s, %s ready" % [Units.q("kg", sim.scraps_kg), Units.q("kg", float(sim.compost.get("fresh_kg", 0.0))), Units.q("kg", float(sim.compost.get("ready_kg", 0.0)))]
			if sim.cellar_capacity() > 0.0:
				detail += "\nin the root cellar: %s of %s" % [Units.num(Units.to_display("kg", sim.food_in_cellar())), Units.q("kg", sim.cellar_capacity())]
			elif sim.clock.season() == "winter" and (sim.food_lots.has("potatoes") or sim.food_lots.has("turnips")):
				detail += "\nroots freezing in the house (no cellar)"
		_stock_labels[r].text = detail
		var value: Label = _stock_values[r]
		value.text = "%s / %s %s%s" % [Units.num(Units.to_display(unit, have)), Units.num(Units.to_display(unit, cap)), Units.label(unit),
			"" if is_inf(days) else "  ·  %s d" % Simulation.fmt(days)]
		var empty: bool = sim.shortages.get(r, false)
		var lowish: bool = r in ["water", "food", "firewood", "hay"] and days < _low_mark(r)
		value.add_theme_color_override("font_color", UiTheme.RED if empty else (UiTheme.AMBER if lowish else UiTheme.INK2))
		_stock_bars[r].value = 100.0 * have / cap if cap > 0.0 else 0.0
	var mlines: Array = sim.Money.lines(sim)
	_money_label.visible = not mlines.is_empty()
	_money_label.text = Units.render("\n".join(PackedStringArray(mlines)))
	_trade_button.visible = sim.Trader.open(sim)
	_trade_button.text = "Behind the counter…" if sim.Trader.followed(sim) else ("Trade at Reed's store…" if sim.Trader.has_store(sim) else "Trade at Reed's…")
	var pol := str(sim.Money.purse(sim).get("policy", ""))
	_money_row.visible = pol != ""
	for k in _money_buttons:
		_money_buttons[k].set_pressed_no_signal(k == pol)


func _refresh_priorities() -> void:
	var c := sim.clock
	_garden_check.set_pressed_no_signal(bool(sim.priorities.get("garden", {}).get("enabled", false)))
	for key in _animal_checks:
		_animal_checks[key].set_pressed_no_signal(bool(sim.priorities.get(key, {}).get("enabled", false)))
	for r in Simulation.RESOURCES:
		if not _priority_checks.has(r):
			continue
		var p: Dictionary = sim.priorities.get(r, {})
		var on := bool(p.get("enabled", false))
		_priority_checks[r].set_pressed_no_signal(on)
		var fill := float(p.get("days", 0)) >= Simulation.PRIORITY_FILL_DAYS
		var text := "keep all there's room for" if fill else "keep %s days" % Simulation.fmt(float(p.get("days", 0)))
		if on:
			var winter := ", winter" if (r == "firewood" and c.season() == "autumn") or r == "hay" else ""
			if r == "hay":
				winter = "; %s fed hay about %d days a winter" % ["the cow is" if sim.cows_word() == "the cow" else "the cows are", sim.winter_feed_days()]
				var want: float = float(p.get("days", 0)) * sim.planning_use(r)
				if want > sim.capacity(r) + 1.0 and not fill:
					winter += "; held to the %s there's room for: build a hay rick for more" % Units.q("kg", sim.capacity(r))
				var spare := sim.hay_spare()
				if spare >= 50.0:
					# hay_spare counts what's needed to the grass while they're on hay, else the whole coming winter.
					winter += "; %s spare to trade (beyond %s)" % [Units.q("kg", spare), "what's needed to the grass" if sim.daily_use("hay") > 0.0 else "the coming winter"]
			text += " (%s%s)" % [Units.q(Simulation.UNITS[r], sim.priority_target(r)), winter]
		else:
			text = "off: you decide"
		_priority_labels[r].text = text
		_priority_labels[r].tooltip_text = text


func _refresh_work() -> void:
	var c := sim.clock
	var hh := sim.household
	_labor_label.text = "Work hours left today  %s / %s h" % [
		Simulation.fmt(hh.labor_left(c, sim.rules)), Simulation.fmt(hh.labor_capacity(c, sim.rules))]
	if sim.walked_today > 0.0:
		_labor_label.text += "\nWalking today  %d min" % roundi(sim.walked_today * 60.0)
		if sim.walk_saved_today >= 0.5 / 60.0:
			_labor_label.text += "  (paths saved %d min)" % roundi(sim.walk_saved_today * 60.0)
	for id in _action_buttons:
		var action: Dictionary = sim.actions()[id]
		var r: String = action["resource"]
		var b: Button = _action_buttons[id]
		var approx := "~" if action.has("variation") or action.get("skill_affects", false) else ""
		var unit: String = Simulation.UNITS.get(r, "kg")
		var what := "%s h → %s+%s %s" % [Simulation.fmt(float(action["hours"])), approx, Units.num(Units.to_display(unit, sim.expected_amount(id))), Units.label(unit)]
		if str(action.get("kind", "")) == "hunt":
			what = "%s h → maybe a deer (%s)" % [Simulation.fmt(float(action["hours"])), Units.q("kg", float(action.get("amount", 25)))]
		if str(action.get("kind", "")) == "butcher":
			var pig := sim.pig_to_butcher("asked")
			what = "%s h → %s" % [Simulation.fmt(float(action["hours"])), "no pig" if pig.is_empty() else "%s, about %s of pork" % [str(pig.get("name", "a pig")),
				Units.q("kg", float(pig.get("weight_kg", 0)) * float(sim.species_rules("pig").get("carcass_share", 0.6)))]]
		_set_row(b, str(action["label"]), what)
		var reason := sim.why_not(id)
		b.disabled = reason != ""
		b.tooltip_text = reason if reason != "" else "Ask for an extra trip: %s" % str(action["label"]).to_lower()
	_queue_label.text = _queue_text()
	var asked := sim.waiting_asked_count()
	_drop_asked.visible = asked > 0
	_drop_asked.text = "Take back the %d trip%s asked for and not started" % [asked, "" if asked == 1 else "s"]


func _refresh_build() -> void:
	for type_id in _build_buttons:
		var why := sim.why_not_build(type_id)
		_build_buttons[type_id].disabled = why != ""
		_build_buttons[type_id].tooltip_text = why if why != "" else str(_build_buttons[type_id].get_meta("tip", ""))
		var tt: Dictionary = sim.structure_types.get(type_id, {})
		_build_buttons[type_id].visible = not (why != "" and (tt.has("requires_knowledge") or (tt.has("available_from_year") and sim.clock.year < int(tt["available_from_year"]))))


## The journal, newest first: the date small and grey, then what happened. The day-to-day trips ("Abel
## brought back 16 gal of water") are left out unless asked for: they were most of the lines.
func _refresh_journal() -> void:
	var routine := _routine_check.button_pressed
	var shown: Array = []
	for i in range(sim.log_lines.size() - 1, -1, -1):
		var line := str(sim.log_lines[i])
		if not routine and line.contains(" brought back "):
			continue
		shown.append(line)
		if shown.size() >= JOURNAL_SHOWN:
			break
	var out := PackedStringArray()
	var grey := UiTheme.INK3.to_html(false)
	for line in shown:
		var t := Units.render(str(line)).replace("[", "[lb]")
		var cut := t.find(" · ")
		if cut > 0:
			out.append("[color=#%s]%s[/color]   %s" % [grey, t.substr(0, cut), t.substr(cut + 3)])
		else:
			out.append(t)
	var text := "\n".join(out)
	if _log_label.text != text:
		_log_label.text = text


func _queue_text() -> String:
	if sim.tasks.is_empty():
		return "No work waiting."
	var lines: Array[String] = []
	for t in sim.tasks:
		var action: Dictionary = sim.actions().get(t["action"], {})
		var label := str(action.get("label", t["action"]))
		var tag := " (routine)" if t.get("routine", false) else ""
		if t["person"] == "":
			var when := "waiting for someone free" if sim.is_work_hour(c_hour()) else "waiting for morning"
			lines.append("• %s%s — %s" % [label, tag, when])
		else:
			var m := sim.household.find(t["person"])
			var left := maxf(float(t["hours"]) - float(t["done"]), 0.0)
			lines.append("• %s%s — %s, about %s h left" % [label, tag, Household.first_name(m), Simulation.fmt(ceilf(left))])
	return "\n".join(PackedStringArray(lines))


func c_hour() -> int:
	return sim.clock.hour


func _refresh_construction() -> void:
	# The project queue: every building staked and not finished, in the order the
	# household will work on them (after the day's needs). Up/down reorders it.
	var sites: Array = sim.projects()
	var going: Array = sim.ways.filter(func(w): return str(w.get("status", "")) != "complete")
	_projects_note.text = "Nothing staked out. Choose something under Build." if sites.is_empty() and going.is_empty() else "Worked in this order, when the day's needs are met. ▲ ▼ to reorder."
	var ids := sites.map(func(b): return str(b["id"]))
	for w in going:
		ids.append("way:" + str(w["id"]))
	for id in _construction_rows.keys():
		if not ids.has(id):
			_construction_rows[id]["box"].queue_free()
			_construction_rows.erase(id)
	var idx := 0
	for b in sites:
		var id := str(b["id"])
		if not _construction_rows.has(id):
			var card := PanelContainer.new()
			card.theme_type_variation = "SubCard"
			var rbox := VBoxContainer.new()
			rbox.add_theme_constant_override("separation", 3)
			card.add_child(rbox)
			var l := _wrapping_label(12)
			var bar := _bar()
			var buttons := HBoxContainer.new()
			var up := _button("▲")
			up.tooltip_text = "Do this one sooner"
			up.pressed.connect(func(): sim.move_project(id, -1))
			var down := _button("▼")
			down.tooltip_text = "Do this one later"
			down.pressed.connect(func(): sim.move_project(id, 1))
			var pause := _button("Set aside")
			pause.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pause.add_theme_font_size_override("font_size", 12)
			pause.pressed.connect(func():
				var bb := sim.find_building(id)
				sim.set_project_suspended(id, not bool(bb.get("suspended", false))))
			var btn := _button("Abandon")
			btn.add_theme_font_size_override("font_size", 12)
			btn.tooltip_text = "Stop building this for good (click twice)"
			var row := {"box": card, "label": l, "bar": bar, "button": btn, "pause": pause, "up": up, "down": down, "armed": false}
			btn.pressed.connect(func():
				if not row["armed"]:
					row["armed"] = true
					btn.text = "Sure?"
					get_tree().create_timer(3.0).timeout.connect(func():
						if is_instance_valid(btn):
							row["armed"] = false
							btn.text = "Abandon")
					return
				sim.cancel_structure(id))
			for x in [up, down, pause, btn]:
				buttons.add_child(x)
			rbox.add_child(l)
			rbox.add_child(bar)
			rbox.add_child(buttons)
			_construction_box.add_child(card)
			_construction_rows[id] = row
		var r: Dictionary = _construction_rows[id]
		_construction_box.move_child(r["box"], idx)
		var c: Dictionary = b.get("construction", {})
		var detail := ""
		if sim.construction_phase(b) == "gathering timber":
			detail = "gathering timber, %s of %s logs" % [Simulation.fmt(float(c["timber_delivered"])), Simulation.fmt(float(c["timber_needed"]))]
		elif sim.construction_phase(b) == "gathering stone":
			detail = "gathering stone, %s of %s" % [Units.num(Units.to_display("kg", float(c.get("stone_delivered", 0)))), Units.q("kg", float(c.get("stone_needed", 0)))]
		else:
			detail = "building, %s of %s h" % [Simulation.fmt(float(c["labor_done"])), Simulation.fmt(float(c["labor_needed"]))]
		var suspended := bool(b.get("suspended", false))
		r["label"].text = "%d. %s: %d%% · %s · %s" % [idx + 1, b["name"], roundi(100.0 * sim.construction_progress(b)), detail, sim.project_status(b)]
		r["label"].modulate = Color(1, 1, 1, 0.55) if suspended else Color(1, 1, 1, 1)
		r["bar"].value = 100.0 * sim.construction_progress(b)
		r["pause"].text = "Take up again" if suspended else "Set aside"
		r["pause"].tooltip_text = "Put the household back to work on it" if suspended else "Nobody works on it until you take it up again; what's gathered stays"
		r["up"].disabled = idx == 0
		r["down"].disabled = idx == sites.size() - 1
		idx += 1
	# Paths, lanes and trails staked out (step 47): after the buildings, one at a time in the order they were staked.
	for w in going:
		var wid := str(w["id"])
		var key := "way:" + wid
		if not _construction_rows.has(key):
			var card2 := PanelContainer.new()
			card2.theme_type_variation = "SubCard"
			var rbox2 := VBoxContainer.new()
			rbox2.add_theme_constant_override("separation", 3)
			card2.add_child(rbox2)
			var l2 := _wrapping_label(12)
			var bar2 := _bar()
			var buttons2 := HBoxContainer.new()
			var look := _button("Show")
			look.add_theme_font_size_override("font_size", 12)
			look.pressed.connect(func(): show_way(wid))
			var stop := _button("Stop here")
			stop.add_theme_font_size_override("font_size", 12)
			stop.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stop.tooltip_text = "Pull up the stakes: what's cut stays as a path (click twice)"
			var row2 := {"box": card2, "label": l2, "bar": bar2, "button": stop, "armed": false}
			stop.pressed.connect(func():
				if not row2["armed"]:
					row2["armed"] = true
					stop.text = "Sure?"
					get_tree().create_timer(3.0).timeout.connect(func():
						if is_instance_valid(stop):
							row2["armed"] = false
							stop.text = "Stop here")
					return
				sim.Ways.call_off(sim, wid))
			buttons2.add_child(look)
			buttons2.add_child(stop)
			rbox2.add_child(l2)
			rbox2.add_child(bar2)
			rbox2.add_child(buttons2)
			_construction_box.add_child(card2)
			_construction_rows[key] = row2
		var r2: Dictionary = _construction_rows[key]
		_construction_box.move_child(r2["box"], idx)
		var pc := 100.0 * float(w.get("hours_done", 0.0)) / maxf(float(w["hours_needed"]), 1.0)
		var state := "staked out, waiting for hands" if str(w.get("status", "")) == "staked" else "being cut, %s of %s h" % [Simulation.fmt(float(w["hours_done"])), Simulation.fmt(float(w["hours_needed"]))]
		if float(w.get("stone_kg", 0.0)) > float(w.get("stone_laid", 0.0)) and float(sim.stock.get("stone", 0.0)) < 50.0:
			state += " · waiting on stone"
		r2["label"].text = Units.render("%d. %s (%s): %d%% · %s" % [idx + 1, w["name"], Simulation.tok("m", float(w["length_m"])), roundi(pc), state])
		r2["bar"].value = pc
		idx += 1


func _refresh_card() -> void:
	if not _card.visible or _card_id == "":
		return
	_card_follow.visible = _card_kind == "person"
	_card_life_heading.visible = true
	if _card_kind == "person":
		_card_garden_box.visible = false
	_card_skills_heading.visible = _card_kind == "person"
	_card_skills.visible = _card_kind == "person"
	_card_animal_box.visible = false
	_card_move.visible = false
	_card_thatch.visible = false
	_card_help_box.visible = false
	_card_way_stop.visible = false
	if _card_kind == "building":
		_refresh_building_card()
		return
	if _card_kind == "way":
		_refresh_way_card()
		return
	if _card_kind == "animal":
		_refresh_animal_card()
		return
	if _card_kind == "visitor":
		_refresh_visitor_card()
		return
	var m := sim.find_person(_card_id)
	if m.is_empty():
		_card.visible = false
		return
	var neighbour := str(m.get("household", sim.household.id)) != sim.household.id
	var c := sim.clock
	var alive := Household.is_alive(m)
	var born: Dictionary = m.get("born", {})
	_card_name.text = ("✝ " if not alive else "") + str(m.get("name", "?"))
	var born_text := "Born %s" % Clock.format_date(int(born.get("year", 0)), int(born.get("month", 1)), int(born.get("day", 1)))
	var info := ""
	if alive:
		var labor := Household.labor_for_age(Household.age_of(m, c), sim.rules)
		info = "Age %d · %s\n%s\nNow: %s\nCondition: %s" % [Household.age_of(m, c), sim.household_name_of(m) + " household" + (" (neighbors)" if neighbour else ""),
			born_text, m.get("activity", ""), CONDITION_TEXT.get(m["condition"], m["condition"])]
		# Down with a sickness taken from somebody (step 60): since when, how hard, who nurses them. Or the flux.
		var sick_lines: Array = sim.Sickness.person_lines(sim, m)
		if sim.Sickness.ill_with(m) != "" and not sick_lines.is_empty():
			info += "\n" + str(sick_lines.pop_front())
		elif m.has("illness"):
			info += " (%s)" % sim.Sickness.illness_name(m)
		if neighbour:
			pass
		elif labor > 0.0:
			info += "\nWork today: %s of %s h" % [Simulation.fmt(float(m["labor_used_today"])), Simulation.fmt(labor)]
		else:
			info += "\nToo young to work"
		var ol: String = sim.Money.outlook(m)
		if ol != "" and not neighbour:
			info += "\n" + ol
		for sl in sick_lines:  # what they have had, and can't take again (step 60)
			info += "\n" + str(sl)
	else:
		var died: Dictionary = m.get("died", {})
		info = "%s\nDied %s, %s, aged %d" % [born_text,
			Clock.format_date(int(died.get("year", 0)), int(died.get("month", 1)), int(died.get("day", 1))),
			sim.death_text(str(died.get("cause", ""))), Household.age_of(m, c)]
	_card_info.text = info

	var names := {"health": "Health", "hydration": "Water", "nourishment": "Food"}
	for key in _card_bars:
		var value := float(m.get(key, 0.0))
		_card_bar_labels[key].text = "%s  %d / 100" % [names[key], roundi(value)]
		_card_bars[key].value = value
		_card_bar_labels[key].visible = alive
		_card_bars[key].visible = alive

	var skill_lines: Array[String] = []
	for id in sim.actions():
		var s := Household.skill(m, id)
		if s > 0.0:
			skill_lines.append("%s  %d%%" % [sim.actions()[id]["label"], roundi(s * 100.0)])
	_card_skills.text = "None yet" if skill_lines.is_empty() else "\n".join(PackedStringArray(skill_lines))

	var hist: Array[String] = []
	for e in m.get("history", []):
		hist.append("%s — %s" % [e.get("date", ""), e.get("event", "")])
	hist.reverse()
	_card_history.text = Units.render("\n".join(PackedStringArray(hist)))


func _refresh_water() -> void:
	var r := sim.water_report()
	var lines: Array[String] = []
	lines.append("Drinking water: %s" % sim.water_level_label(float(r["drinking"])))
	var where := "from the well" if str(r["source"]) == "the well" else "from the creek"
	lines.append("Fetched %s: %s there" % [where, sim.water_level_label(float(r["spot"]))])
	var c := sim.my_claim()
	if not c.is_empty():
		lines.append("The creek leaving your land: %s" % sim.water_level_label(float(r["leaving"])))
	var flow := float(r["flow"])
	var low := flow < 0.2
	lines.append("Creek flow %s m³/s%s" % [Simulation.fmt(snappedf(flow, 0.01)), " (low: waste concentrates)" if low else ""])
	var pr := sim.privy()
	if pr.is_empty():
		lines.append("No privy: waste is scattered round the house")
	else:
		var pp := WorldData.vec3(pr["position"])
		lines.append("Privy: about %d%% seeps into the creek" % roundi(100.0 * sim.seep_share(pp, float(sim.water_rules.get("privy_seep_length_m", 10.0)))))
	var ill := sim.household.living().filter(func(m): return m.has("illness") and sim.Sickness.ill_with(m) == "")
	if not ill.is_empty():
		lines.append("Down with the flux: %s" % ", ".join(PackedStringArray(ill.map(func(m): return Household.first_name(m)))))
	_water_label.text = Units.render("\n".join(PackedStringArray(lines)))


## Who is staying with the Hales just now (Clark Beddows in the old cabin).
func _staying_text() -> String:
	var parts: Array = []
	for v in sim.visits:
		if str(v.get("status", "")) == "staying":
			var oc: Dictionary = sim.find_building(str(v.get("lodging", "")))
			var until: Array = sim.Exchange.ymd_of(int(v.get("until", 0)))
			parts.append("Wintering here: %s, in the %s until %s · has worked %d hours for you" % [v["name"], str(oc.get("name", "old cabin")).to_lower(), Clock.format_date(until[0], until[1], until[2]), int(v.get("hours", 0))])
	return "\n".join(PackedStringArray(parts))


## The neighbors: one card a family, folded to a line (who, how many, how they stand); click a family to unfold
## its card (and fold the one that was open). Only one family is open at a time.
func _refresh_neighbors() -> void:
	# What's waiting to be answered, at the top: click to see it.
	var pending := sim.requests.filter(func(r): return str(r.get("status", "")) == "pending")
	var asking_key := ",".join(PackedStringArray(pending.map(func(r): return str(r["id"]))))
	if str(_asking_box.get_meta("key", "-")) != asking_key:
		_asking_box.set_meta("key", asking_key)
		for c in _asking_box.get_children():
			c.queue_free()
		for r in pending:
			var b := _row_button("Button", true)
			_set_row(b, str(r.get("title", "A request")), "waiting since %s · click to answer" % str(r.get("date", "")))
			var rid := str(r["id"])
			b.pressed.connect(func(): show_request(rid))
			_asking_box.add_child(b)
	if _staying_label == null:
		_staying_label = _wrapping_label(12)
		_staying_label.theme_type_variation = "Muted"
		_neighbors_box.get_parent().add_child(_staying_label)
		_neighbors_box.get_parent().move_child(_staying_label, _neighbors_box.get_index())
	_staying_label.text = _staying_text()
	_staying_label.visible = _staying_label.text != ""
	var key := ""
	for n in sim.neighbors:
		key += str(n["id"]) + ":" + str((n["members"] as Array).size()) + str(n.has("left")) + ";"
	if key != _neighbors_key:
		_neighbors_key = key
		for child in _neighbors_box.get_children():
			_neighbors_box.remove_child(child)
			child.queue_free()
		_neighbor_buttons.clear()
		_neighbor_lines.clear()
		_neighbor_trade.clear()
		_neighbor_ask.clear()
		_neighbor_cards.clear()
		if sim.neighbors.is_empty():
			var l := Label.new()
			l.theme_type_variation = "Muted"
			l.text = sim.our("None yet. The Hales are alone in the valley.") if _staying_text() == "" else ""
			_neighbors_box.add_child(l)
		for n in sim.neighbors:
			var nid := str(n["id"])
			if str(n.get("kind", "")) == "trader" and sim.Trader.followed(sim):
				continue  # the store is the household's now: it's behind the counter, in Stores (step 52)
			var card := PanelContainer.new()
			card.theme_type_variation = "SubCard"
			_neighbors_box.add_child(card)
			var cv := VBoxContainer.new()
			cv.add_theme_constant_override("separation", 3)
			card.add_child(cv)
			var hb := _row_button()
			(hb.get_meta("left") as Label).theme_type_variation = "Name"
			hb.tooltip_text = "Click to unfold or fold this family's card"
			hb.pressed.connect(func():
				_family_open = "" if _family_open == nid else nid
				_refresh_family_folds()
				_fit_pane.call_deferred())
			cv.add_child(hb)
			var detail := VBoxContainer.new()
			detail.add_theme_constant_override("separation", 2)
			cv.add_child(detail)
			_neighbor_cards[nid] = {"button": hb, "detail": detail}
			var head := _wrapping_label(12)
			head.theme_type_variation = "Muted"
			head.custom_minimum_size = Vector2(280, 0)
			detail.add_child(head)
			_neighbor_lines[nid] = head
			for m in n["members"]:
				var b := _row_button("Row", true)
				b.pressed.connect(show_person.bind(str(m["id"])))
				detail.add_child(b)
				_neighbor_buttons[str(m["id"])] = b
			var trade := _wrapping_label(12)
			trade.theme_type_variation = "Muted"
			trade.custom_minimum_size = Vector2(280, 0)
			detail.add_child(trade)
			_neighbor_trade[nid] = trade
			if n.has("left"):
				continue
			if str(n.get("kind", "")) == "trader":
				var tb := _button("Trade at Reed's…")
				tb.pressed.connect(_open_trade)
				detail.add_child(tb)
				continue
			var deal := _button("Make a deal with the %s…" % sim.Settlers.plural(n))
			deal.pressed.connect(_open_deal.bind(nid))
			detail.add_child(deal)
			var ask := _button("Ask the %s for food…" % sim.Settlers.plural(n))
			ask.tooltip_text = "Opens a deal: food from them, paid in your work. Change it before you ask."
			ask.pressed.connect(_ask_for_food.bind(nid))
			ask.visible = false  # only when the Hales are running short
			detail.add_child(ask)
			_neighbor_ask[nid] = ask
		_refresh_family_folds(false)
	for n in sim.neighbors:
		var nid := str(n["id"])
		var cardrec: Dictionary = _neighbor_cards.get(nid, {})
		if not cardrec.is_empty():
			var alive: int = (n["members"] as Array).filter(func(m): return Household.is_alive(m)).size()
			var name := "The %s" % sim.Settlers.plural(n)
			var line := "%d · %s" % [alive, sim.Exchange.regard_label(sim, n)]
			if str(n.get("kind", "")) == "trader":
				name = "Jonas Reed"
				line = "trader · " + sim.Money.dollars(int(n["stock"].get("coin", 0)))
			elif str(n.get("trade", "")) != "":
				line = "%s · %s" % [str(n["trade"]), line]
			var short: Dictionary = n.get("short", {})
			if str(n.get("kind", "")) == "gone" or n.has("died_out"):
				line = "all gone %s" % str(n["left"])  # (the household that died: step 51)
			elif n.has("left"):
				line = "left %s" % str(n["left"])
			elif not short.is_empty():
				line = "short of " + ", ".join(PackedStringArray(short.keys()))
			_set_row(cardrec["button"], name, line, UiTheme.INK3 if n.has("left") else Color(0, 0, 0, 0))
			(cardrec["button"].get_meta("right") as Label).add_theme_color_override("font_color", UiTheme.AMBER if not short.is_empty() and not n.has("left") else UiTheme.INK3)
		if nid != _family_open:
			continue  # a folded card needs only its line
		var head: Label = _neighbor_lines.get(nid)
		if head:
			var cab: Dictionary = {}
			for bld in n["buildings"]:
				if str(bld.get("type", "")) in ["log_cabin", "trading_post"]:
					cab = bld
			var state := "camped on their claim"
			if str(n.get("lodging", "")) != "":
				var lb: Dictionary = sim.find_building(str(n["lodging"]))
				state = sim.owns("wintering in the %s' %s (leased)" % [sim.household.plural(), str(lb.get("name", "old cabin")).to_lower()])
			if not cab.is_empty() and str(n.get("lodging", "")) != "" and str(cab.get("status", "")) != "complete":
				state += ", building their own cabin (%d%%)" % roundi(100.0 * float(cab["construction"]["labor_done"]) / maxf(float(cab["construction"]["labor_needed"]), 1.0))
			elif not cab.is_empty():
				if str(cab.get("status", "")) == "complete":
					state = "in their cabin since %s" % str(cab.get("completed", ""))
				else:
					state = "building their cabin (%d%%)" % roundi(100.0 * float(cab["construction"]["labor_done"]) / maxf(float(cab["construction"]["labor_needed"]), 1.0))
			var claim := {}
			for cl in sim.claims:
				if str(cl["id"]) == str(n.get("claim", "")):
					claim = cl
			var st: Dictionary = n["stock"]
			var ab: Button = _neighbor_ask.get(nid)
			if ab:
				ab.visible = sim.Exchange.hales_short_of_food(sim) and not n.has("left")
			var tl: Label = _neighbor_trade.get(nid)
			if tl:
				var lines: Array = sim.Exchange.summary_lines(sim, n)
				if bool(n.get("warned", false)) and not n.has("left"):
					lines.push_front("They're thinking of leaving the valley.")
				var pigs: Array = []
				for a in n.get("animals", []):
					if bool(a.get("alive", true)) and str(a.get("species", "")) == "pig":
						var kind := "piglet" if sim.animal_age_days(a) < 60.0 else ("sow" if str(a.get("sex", "")) == "female" else ("boar" if not bool(a.get("castrated", false)) else "barrow"))
						pigs.append("%s (%s%s)" % [a["name"], kind, ", in pig" if bool(a.get("in_pig", false)) else ""])
				if not pigs.is_empty():
					lines.append("Pigs: " + ", ".join(PackedStringArray(pigs)))
				lines.append_array(sim.Cattle.card_lines(sim, n))
				lines.append_array(sim.Learning.card_lines(sim, n))
				if not sim.Settlers.party_of(sim, n).is_empty():
					var pl := "Came up the road with %s" % sim.Settlers.party_names(sim, n)
					if n.has("shares_claim_of"):
						pl += "; sharing their lot"
					if float(n.get("party_hours", 0.0)) > 0.0:
						pl += "; %d hours at their raisings" % roundi(float(n["party_hours"]))
					lines.append(pl)
				if n.has("book"):
					lines.append("Reed's book: %s owed · standing %s" % [sim.Money.dollars(int(n["book"].get("owed", 0))), sim.Trader.standing_label(sim, n)])
				if float(n.get("bartered_kg", 0.0)) > 0.0:
					lines.append("Traded with travellers on the road for %s of flour" % Simulation.tok("kg", float(n["bartered_kg"])))
				var recent: Array = sim.Exchange.recent_ledger(sim, nid, 3)
				if not recent.is_empty():
					lines.append("Lately: " + "; ".join(PackedStringArray(recent)))
				tl.text = Units.render("\n".join(PackedStringArray(lines)))
			head.text = Units.render("Arrived %s · %s\n%s · food %s · water %s" % [str(n["arrived"]),
				("claim " + Simulation.tok("land", sim.claim_area_m2(claim))) if not claim.is_empty() else "no claim yet", state,
				Simulation.tok("kg", float(st.get("food", 0))), Simulation.tok("L", float(st.get("water", 0)))])
			if str(n.get("kind", "")) == "trader":
				var p: Dictionary = sim.Trader.post(sim)
				var where := "trading from his wagon while his post goes up"
				if not cab.is_empty() and str(cab.get("status", "")) != "complete":
					where = "building his trading post (%d%%), trading from his wagon" % roundi(100.0 * float(cab["construction"]["labor_done"]) / maxf(float(cab["construction"]["labor_needed"]), 1.0))
				if not p.is_empty():
					where = "keeping %s on the road" % str(p.get("name", "his post"))
				head.text = Units.render("Settled %s · %s\n%s · coin %s" % [str(n["arrived"]), ("lot " + Simulation.tok("land", sim.claim_area_m2(claim))) if not claim.is_empty() else "no lot", where, sim.Money.dollars(int(st.get("coin", 0)))])
			if str(n.get("kind", "")) == "gone" or n.has("died_out"):
				head.text = "Came %s · the last of them died %s. Their place stands as they left it, their graves by the house." % [str(n["arrived"]), str(n["left"])]
			elif n.has("left"):
				head.text = "Arrived %s · left the valley %s. %s. Their cabin stands empty." % [str(n["arrived"]), str(n["left"]), str(n.get("left_why", ""))]
		for m in n["members"]:
			var b: Button = _neighbor_buttons.get(str(m["id"]))
			if b:
				var alive_m := Household.is_alive(m)
				var who := ("✝ %s" % m["name"]) if not alive_m else "%s, %d" % [m["name"], Household.age_of(m, sim.clock)]
				var doing := str(m.get("activity", "")) + ("  · %s" % sim.Sickness.illness_name(m) if m.has("illness") else "")
				_set_row(b, who, doing, UiTheme.AMBER if m.has("illness") else Color(0, 0, 0, 0))
				b.tooltip_text = "%s · %s" % [who, doing]


func _refresh_family_folds(refresh := true) -> void:
	for nid in _neighbor_cards:
		var rec: Dictionary = _neighbor_cards[nid]
		rec["detail"].visible = nid == _family_open
	if refresh and _family_open != "" and _open_section == "Neighbors":
		_refresh_neighbors()


func _refresh_land() -> void:
	_refresh_country()
	var c := sim.my_claim()
	if c.is_empty():
		_land_label.text = "No claim."
		_mark_button.disabled = true
		return
	var lines: Array[String] = []
	lines.append("Home lot: %s  (%s × %s)" % [Units.q("land", sim.claim_area_m2(c)), Units.q("m", float(c["width"])), Units.q("m", float(c["depth"]))])
	if str(c.get("status", "")) == "marked":
		lines.append("Bounds marked %s (corner %s)" % [str(c.get("marked", "")), str(c.get("corners", "stones"))])
	else:
		lines.append("Claimed since %s; not yet marked on the ground" % str(c.get("since", "")))
	var inside := sim.claim_contents(c)
	lines.append("%s of creek bank · %d trees · %d rocks · %d buildings" % [Units.q("m", sim.claim_frontage_m(c)),
		int(inside["trees"]), int(inside["rocks"]), int(inside["buildings"])])
	for line in sim.Property.land_lines(sim):
		lines.append(Units.render(str(line)))
	for line in sim.Roads.land_lines(sim):
		lines.append(Units.render(str(line)))
	for line in sim.Land.land_lines(sim):
		lines.append(Units.render(str(line)))
	for line in sim.Township.land_lines(sim) + sim.School.land_lines(sim) + sim.Pasture.land_lines(sim) + sim.Trader.lines(sim):
		lines.append(Units.render(str(line)))
	var zone_m2 := pow(float(sim.zone().get("size_m", 256)), 2.0)
	var claimed := 0.0
	for other in sim.claims:
		claimed += sim.claim_area_m2(other)
	lines.append("Unclaimed land in the valley: %s" % Units.q("land", maxf(zone_m2 - claimed, 0.0)))
	for ag in sim.agreements:
		lines.append("Agreed %s: %s (%s)" % [str(ag["date"]), _sentence_case(str(ag["title"]).trim_prefix("The first agreement: ")), " and ".join(PackedStringArray(ag.get("parties", [])))])
	_land_label.text = "\n".join(PackedStringArray(lines))
	var why := sim.why_not_mark()
	_mark_button.disabled = why != ""
	var marking := sim.tasks.any(func(t): return t["action"] == "mark_bounds")
	_mark_button.text = "Being marked…" if marking else ("Bounds marked" if str(c.get("status", "")) == "marked" else "Mark the bounds (%s h)" % Simulation.fmt(sim.marking_hours(c)))
	_mark_button.tooltip_text = why if why != "" else "Walk the bounds, blaze trees on the line and set a stone at each corner (%s of stone from the heap, or oak posts)." % Units.q("kg", 4.0 * float(sim.land_rules.get("marking", {}).get("corner_stone_kg", 40)))
	_redraw_button.disabled = _claim_editing


## The animals list: one line each, click to see the animal.
func _refresh_animals() -> void:
	var pl: Array = sim.Pasture.animal_lines(sim)
	_pasture_label.visible = not pl.is_empty()
	if not pl.is_empty():
		_pasture_label.text = Units.render("\n".join(PackedStringArray(pl)))
	var pb: String = sim.Pasture.toggle_label(sim)
	_pasture_button.visible = pb != ""
	_pasture_button.text = pb
	var living := _animal_lines()
	var key := ",".join(PackedStringArray(living.map(func(a): return str(a["id"]))))
	if key != _animal_list_key:
		_animal_list_key = key
		for child in _animals_box.get_children():
			_animals_box.remove_child(child)
			child.queue_free()
		_animal_buttons.clear()
		for a in living:
			var b := _row_button("Row", true)
			b.pressed.connect(show_animal.bind(str(a["id"])))
			_animals_box.add_child(b)
			_animal_buttons[str(a["id"])] = b
		if living.is_empty():
			var none := Label.new()
			none.text = "None"
			_animals_box.add_child(none)
	for a in living:
		var b: Button = _animal_buttons.get(str(a["id"]))
		if b:
			var flag := "" if float(a.get("health", 100)) >= 70.0 else "  [poorly]"
			var group: Array = a.get("_group", [])
			var text := ""
			if group.size() > 1:
				var total := 0.0
				for g in group:
					total += float(g.get("weight_kg", 0))
				text = Units.render("%s's litter: %d young pigs · ~%s each (%s)" % [_mother_name(a), group.size(),
					Simulation.tok("kg", total / group.size()), str(a.get("role", ""))]) + flag
			else:
				text = Units.render(sim.animal_summary(a)) + flag
			var cut := text.find(" · ")
			_set_row(b, text.substr(0, cut) if cut > 0 else text, text.substr(cut + 3) if cut > 0 else "", UiTheme.AMBER if flag != "" else Color(0, 0, 0, 0))
			b.tooltip_text = text


## One line per animal, except a litter of young pigs with the same job, which shares a line.
func _animal_lines() -> Array:
	var lines: Array = []
	var litters := {}
	for a in sim.living_animals():
		var born: Dictionary = a.get("born", {})
		var key := "%s|%s|%d-%d-%d" % [a["species"], a.get("role", ""), int(born.get("year", 0)), int(born.get("month", 0)), int(born.get("day", 0))]
		if str(a["species"]) == "pig" and sim.animal_age_text(a).ends_with("months") and str(a.get("role", "")) != "breeding" \
				and _mother_name(a) != "The sow":
			if litters.has(key):
				(litters[key]["_group"] as Array).append(a)
				continue
			var head: Dictionary = a.duplicate()
			head["_group"] = [a]
			litters[key] = head
			lines.append(head)
		else:
			lines.append(a)
	return lines


func _mother_name(a: Dictionary) -> String:
	for e in a.get("history", []):
		var ev := str(e.get("event", ""))
		if ev.begins_with("Born to "):
			return ev.trim_prefix("Born to ")
	return "The sow"


## A visitor: a caller at the door, or Clark Beddows wintering in the old cabin.
func _refresh_visitor_card() -> void:
	var v: Dictionary = sim.Visitors.find_visit(sim, _card_id)
	if v.is_empty():
		_card.visible = false
		return
	_card_follow.visible = false
	_card_skills_heading.visible = false
	_card_skills.visible = false
	_card_garden_box.visible = false
	_card_life_heading.visible = false
	_card_name.text = sim.Visitors.display_name(v)
	_card_info.text = Units.render("\n".join(PackedStringArray(sim.Visitors.card_lines(sim, v))))
	for key in _card_bars:
		_card_bar_labels[key].visible = false
		_card_bars[key].visible = false
	_card_skills.text = ""
	_card_history.text = ""


func _refresh_animal_card() -> void:
	var a := {}
	for x in sim.household.animals:
		if str(x["id"]) == _card_id:
			a = x
	if a.is_empty():
		_card.visible = false
		return
	var sp := str(a["species"])
	var alive := bool(a.get("alive", true))
	_card_name.text = ("✝ " if not alive else "") + str(a.get("name", "?"))
	var lines: Array[String] = []
	var age := sim.animal_age_text(a)
	var sex := str(a.get("sex", ""))
	match sp:
		"cow":
			lines.append("Milk cow%s" % ((", " + age) if age != "" else ""))
		"pig":
			# (A male kept whole is a boar, whatever is to be done with him; a barrow is one that was cut: step 59.)
			lines.append("%s%s" % ["Sow" if sex == "female" and str(a.get("role", "")) == "breeding" else ("Gilt" if sex == "female" else ("Barrow" if bool(a.get("castrated", false)) else "Boar")),
				(", " + age) if age != "" else ""])
		"chickens":
			lines.append("The flock: %d hens, %d rooster%s%s" % [int(a.get("hens", 0)), int(a.get("roosters", 0)),
				"" if int(a.get("roosters", 0)) == 1 else "s", (", %d chicks" % int(a["chicks"])) if int(a.get("chicks", 0)) > 0 else ""])
	if alive:
		var housed := sim.is_housed(sp)
		var shelter := sim.has_shelter(sp)
		match sp:
			"cow":
				var out_now := "out at pasture"
				if not housed and bool(sim.grazing.get("up", false)):
					# Up with the valley's herd on the summer pasture (step 53).
					var sh := float(sim.grazing.get("found", 0.0)) / maxf(float(sim.grazing.get("want", 1.0)), 0.01)
					var below: bool = sim.Meadows.herd_down(sim)
					out_now = sim.Pasture.where_now(sim) + " with the valley's herd" + ("" if sh >= 0.95 else (": that is eaten down too, and the herd ranges for the rest" if below else ", ranging the woods beyond it: its grass is eaten down"))
					if str(a.get("role", "")) != "calf" and a.has("calved") and sim.cow_lactation(a) > 0.0:
						out_now += "; home each evening to be milked" if below else "; down each evening to be milked"
				elif not housed and not sim.grazing.is_empty():
					# Where the grass is (step 49): the near ground, or the woods once it's eaten down.
					var share := float(sim.grazing.get("found", 0.0)) / maxf(float(sim.grazing.get("want", 1.0)), 0.01)
					out_now = "out at pasture near the house" if share >= 0.95 else ("ranging the woods: the grass near the house is eaten down" if share < 0.2 else "at pasture near the house, and ranging the woods for the rest")
				lines.append("Now: " + ("in the barn" if housed and shelter else ("kept in by the house, fed hay" if housed else out_now)))
				lines.append("Milk: %s today (%d%% of her best)" % [Units.q("kg", float(a.get("milk_today", 0.0))), roundi(100.0 * float(a.get("milk_factor", 1.0)))])
				if housed:
					lines.append("Eats %s of hay a day" % Units.q("kg", sim.animal_hay_need() ))
				if not shelter:
					lines.append("No barn: she suffers in hard cold.")
			"pig":
				lines.append("Weight: %s" % Units.q("kg", float(a.get("weight_kg", 0))))
				lines.append("Now: " + ("kept in and fed scraps and grain" if housed else "rooting in the woods"))
				match str(a.get("role", "")):
					"fattening":
						lines.append("Being fattened: butchered when it turns cold (from mid-November)")
					"breeding":
						lines.append("Kept for breeding: farrows each spring")
					_:
						lines.append("Kept")
				_card_animal_box.visible = true
				for rb in _card_animal_box.get_children():
					(rb as Button).set_pressed_no_signal(str(rb.get_meta("role")) == str(a.get("role", "")))
			"chickens":
				lines.append("Eggs today: %d" % int(a.get("eggs_today", 0)))
				lines.append("Now: " + ("shut in the coop" if shelter and (sim.clock.hour < 6 or sim.clock.hour >= 20) else ("kept in and fed" if housed else "pecking round the yard")))
				if not shelter:
					lines.append("No coop: foxes may take a hen at night.")
	else:
		var died: Dictionary = a.get("died", {})
		lines.append("%s %s" % ["Butchered" if str(died.get("cause", "")) == "butchered" else "Died",
			Clock.format_date(int(died.get("year", 0)), int(died.get("month", 1)), int(died.get("day", 1)))])
	_card_info.text = Units.render("\n".join(PackedStringArray(lines)))
	if _card_garden_box.visible:
		_card_garden_box.visible = false
	for key in _card_bars:
		var show: bool = key == "health" and alive and sp != "chickens"
		_card_bar_labels[key].visible = show
		_card_bars[key].visible = show
	_card_bar_labels["health"].text = "Health  %d / 100" % roundi(float(a.get("health", 100)))
	_card_bars["health"].value = float(a.get("health", 100))
	_card_skills.text = ""
	var hist: Array[String] = []
	for e in a.get("history", []):
		hist.append("%s — %s" % [e.get("date", ""), e.get("event", "")])
	hist.reverse()
	_card_history.text = Units.render("\n".join(PackedStringArray(hist)))


func _refresh_building_card() -> void:
	var b := sim.find_any_building(_card_id)
	if b.is_empty():
		_card.visible = false
		return
	var owner_n: Dictionary = sim.Settlers.find(sim, str(b.get("owner", "")))
	if not owner_n.is_empty():
		_refresh_neighbor_building_card(b, owner_n)
		return
	var t: Dictionary = sim.structure_types.get(str(b.get("type", "")), {})
	var fp: Dictionary = b.get("footprint", {})
	var complete := str(b.get("status", "complete")) == "complete"
	_card_name.text = str(b.get("name", "Building"))
	var lines: Array[String] = []
	lines.append("%s · %s × %s %s" % [str(b.get("type", "")).capitalize(), Units.num(Units.to_display("ft", float(fp.get("width", 0)))),
		Units.num(Units.to_display("ft", float(fp.get("depth", 0)))), Units.label("ft")])
	if complete:
		if b.has("construction_year"):
			lines.append("Built %s" % str(b.get("completed", int(b["construction_year"]))))
		if b.has("condition"):
			lines.append("Condition %d / 100" % roundi(float(b["condition"])))
		if b.has("occupancy_capacity"):
			if str(b["id"]) == sim.household.home:
				lines.append("Home of the %s household (room for %d)" % [sim.household.family_name, int(b["occupancy_capacity"])])
			elif b.has("occupant"):
				lines.append("Lived in by %s" % str(b["occupant"]))
			else:
				lines.append("Empty: room for a family of %d" % int(b["occupancy_capacity"]))
		for pl in sim.Property.building_lines(sim, b):
			lines.append(Units.render(str(pl)))
	else:
		lines.append("Under construction: %s (%d%%)" % [sim.construction_phase(b), roundi(100.0 * sim.construction_progress(b))])
		var ph := sim.build_phase(b)
		if int(ph.get("needs_crew", 1)) > 1 and sim.construction_phase(b) == str(ph["label"]).to_lower():
			lines.append("Heavy lifting: goes at half pace with only one adult on it.")
	if t.has("description"):
		lines.append(Units.render(str(t["description"])))
	if str(b.get("type", "")) == "hay_meadow" and complete:
		# Step 48: what it cuts, and what's been cut this summer.
		var season := sim.meadow_season_kg(b)
		var from := int(b.get("meadow_from", sim.clock.year))
		if sim.clock.year < from:
			lines.append("Sown; it cuts from the summer of %d: about %s a summer" % [from, Units.q("kg", season)])
		else:
			var cut := float(b.get("meadow_cut", 0.0)) if int(b.get("meadow_year", 0)) == sim.clock.year else 0.0
			lines.append("This summer: %s cut of about %s" % [Units.q("kg", cut), Units.q("kg", season)])
		lines.append("Haying here gets %d%% more for the work than the wild grass" % roundi((float(sim.meadow_rules().get("yield_factor", 1.5)) - 1.0) * 100.0))
	if complete and str(b.get("type", "")) == "hay_rick":
		var hr: Dictionary = sim.animal_rules.get("hay", {})
		var kg := float(sim.rick_loads().get(str(b["id"]), 0.0))
		var cap := float(t.get("effects", {}).get("storage_capacity", {}).get("hay", 2500))
		lines.append("Hay in it: %s of %s" % [Units.q("kg", kg), Units.q("kg", cap)] if kg > 0.0 else "Empty: hay goes in the loft (or the stack by the house) first")
		var per_year := func(rate: float) -> int: return roundi(100.0 * (1.0 - pow(1.0 - rate, 365.0)))
		if sim.rick_thatched(b):
			lines.append("Thatched %s: the hay loses about %d%% a year (unthatched, %d%%)" % [str(b.get("thatched", b["thatched_year"])), per_year.call(float(hr.get("spoil_per_day_thatched", 0.0003))), per_year.call(float(hr.get("spoil_per_day_outside", 0.0008)))])
		else:
			lines.append("Not thatched: the hay loses about %d%% a year (thatched, %d%%)%s" % [per_year.call(float(hr.get("spoil_per_day_outside", 0.0008))), per_year.call(float(hr.get("spoil_per_day_thatched", 0.0003))), "; the old thatch is worn" if b.has("thatched_year") else ""])
		var why := sim.why_not_thatch(b)
		if not sim.rick_thatched(b):
			_card_thatch.visible = true
			_card_thatch.disabled = why != ""
			_card_thatch.text = "Rethatch the rick (a day's work)" if b.has("thatched_year") else "Thatch the rick (a day's work)"
			_card_thatch.tooltip_text = why if why != "" else "Cut rushes and long grass and thatch its top. Lasts about %d years." % int(hr.get("thatch_lasts_years", 3))
	if complete and str(b.get("type", "")) == "privy":
		var pp := WorldData.vec3(b["position"])
		lines.append(Units.render(sim.water_placement_note("privy", pp.x, pp.z)))
	if complete and str(b.get("type", "")) == "well":
		lines.append("Water here: %s" % sim.water_level_label(sim.well_conc(b)))
		var wp := WorldData.vec3(b["position"])
		lines.append(Units.render(sim.water_placement_note("well", wp.x, wp.z)))
	if complete and sim.terrain and not str(b.get("type", "")) in ["hay_meadow", "garden_plot"]:  # no floor to flood
		var margin := sim.floor_above_banks(b)
		lines.append("Floor %s the creek banks · flood risk %s" % [
			(Units.q("ft", absf(margin)) + (" above" if margin >= 0.0 else " below")), Simulation.flood_risk_label(margin)])
	var builders: Array = b.get("construction", {}).get("builders", [])
	if not builders.is_empty():
		lines.append("Builders: %s" % ", ".join(PackedStringArray(builders)))
	_card_info.text = "\n".join(PackedStringArray(lines))
	if sim.is_house(b) and str(b["id"]) != sim.household.home and complete:
		var why := sim.why_not_move(str(b["id"]))
		_card_move.visible = true
		_card_move.disabled = why != ""
		_card_move.tooltip_text = why if why != "" else "The family moves in; the old house stays, empty."
	if b.has("garden"):
		_refresh_garden_controls(b)
	elif _card_garden_box.visible:
		_card_garden_box.visible = false
	for key in _card_bars:
		_card_bar_labels[key].visible = false
		_card_bars[key].visible = false
	_card_skills.text = ""
	var hist: Array[String] = []
	for e in b.get("history", []):
		var when := str(e.get("date", e.get("year", "")))
		if when.ends_with(".0"):
			when = when.trim_suffix(".0")
		hist.append("%s — %s" % [when, str(e.get("event", "")).capitalize() if str(e.get("event", "")) == "constructed" else e.get("event", "")])
	hist.reverse()
	_card_history.text = Units.render("\n".join(PackedStringArray(hist)))


## A neighbour's building: look, don't touch. Who it belongs to, how it's
## coming along, and for a garden, what's in each bed.
func _refresh_neighbor_building_card(b: Dictionary, n: Dictionary) -> void:
	var fp: Dictionary = b.get("footprint", {})
	var complete := str(b.get("status", "complete")) == "complete"
	var fam := sim.Settlers.plural(n)
	_card_name.text = str(b.get("name", "Building"))
	var lines: Array[String] = []
	lines.append("%s · %s × %s %s" % [str(b.get("type", "")).capitalize(), Units.num(Units.to_display("ft", float(fp.get("width", 0)))),
		Units.num(Units.to_display("ft", float(fp.get("depth", 0)))), Units.label("ft")])
	lines.append("Belongs to the %s (neighbors)" % fam)
	match str(b.get("type", "")):
		"camp":
			lines.append("Their wagon and a lean-to: where they lived while they built." if str(n.get("home", "")) != "" else "Their wagon and a lean-to: where they live until their cabin is up.")
		"log_cabin":
			if complete:
				lines.append("Home of the %s, since %s" % [fam, str(b.get("completed", "?"))] if str(n.get("home", "")) == str(b["id"]) else "Empty")
	if not complete and b.has("construction"):
		var c: Dictionary = b["construction"]
		lines.append("Under construction: %s (%d%%)" % [sim.construction_phase(b), roundi(100.0 * sim.construction_progress(b))])
		lines.append("Logs %d / %d · stone %s / %s · work %d / %d hours" % [roundi(float(c.get("timber_delivered", 0))), roundi(float(c.get("timber_needed", 0))),
			Units.q("kg", float(c.get("stone_delivered", 0))), Units.q("kg", float(c.get("stone_needed", 0))), roundi(float(c.get("labor_done", 0))), roundi(float(c.get("labor_needed", 0)))])
		var bl: Array = c.get("builders", [])
		if not bl.is_empty():
			lines.append("Working on it so far: %s" % ", ".join(PackedStringArray(bl.map(func(x): return str(x)))))
	if b.has("garden"):
		var area := float(b["garden"].get("bed_area_m2", 70))
		var i := 0
		for bed in b["garden"]["beds"]:
			i += 1
			var st := str(bed["state"])
			var crop: Dictionary = sim.crops().get(str(bed.get("crop", "")) if str(bed.get("crop", "")) != "" else str(bed.get("plan", "")), {})
			var lab := str(crop.get("label", bed.get("plan", "")))
			match st:
				"growing":
					lines.append("Bed %d: %s, growing (%d%%) · condition %d%%" % [i, lab.to_lower(), roundi(100.0 * sim.bed_growth(bed)), roundi(100.0 * float(bed["condition"]))])
				"lifted":
					lines.append("Bed %d: %s, lifted" % [i, lab.to_lower()])
				_:
					lines.append("Bed %d: waiting for %s" % [i, lab.to_lower()])
		lines.append("Beds of %s each" % Units.q("m2", area))
		var hk := float(n["garden"].get("harvest_kg", 0.0))
		if hk > 0.0:
			lines.append("Lifted so far this year: %s" % Units.q("kg", hk))
	if complete and sim.terrain and str(b.get("type", "")) in ["log_cabin", "camp"]:
		var margin := sim.floor_above_banks(b)
		lines.append("Floor %s the creek banks · flood risk %s" % [
			(Units.q("ft", absf(margin)) + (" above" if margin >= 0.0 else " below")), Simulation.flood_risk_label(margin)])
	_card_info.text = Units.render("\n".join(PackedStringArray(lines)))
	_card_move.visible = false
	_card_thatch.visible = false
	_card_garden_box.visible = false
	# Lend a hand (step 46).
	if not complete and b.has("construction"):
		_card_help_box.visible = true
		var why: String = sim.Exchange.why_not_help(sim, b)
		for hb in _card_help_buttons:
			hb.disabled = why != ""
			hb.tooltip_text = why
		var notes: Array[String] = []
		var coming: float = sim.Exchange.help_on_the_way(sim, str(b["id"]))
		if coming > 0.0:
			notes.append("Your help on the way: %d hours." % roundi(coming))
		notes.append("Whoever's free and best at it goes, once your own water, food and animals are seen to: felling for it, then stone, then building.")
		var owed: float = sim.Exchange.hours_owed(sim, str(n["id"]), "hales")
		var owe_them: float = sim.Exchange.hours_owed(sim, "hales", str(n["id"]))
		if owe_them > 0.0:
			notes.append("You owe the %s %d hours: these pay that off first." % [fam, roundi(owe_them)])
		notes.append("Change work: they'll work the hours back for you%s." % (" (they owe you %d already)" % roundi(owed) if owed > 0.0 else ""))
		if why != "":
			notes.append(why)
		_card_help_note.text = " ".join(PackedStringArray(notes))
	for key in _card_bars:
		_card_bar_labels[key].visible = false
		_card_bars[key].visible = false
	_card_skills.text = ""
	var hist: Array[String] = []
	for e in b.get("history", []):
		hist.append("%s — %s" % [str(e.get("date", "")), str(e.get("event", ""))])
	hist.reverse()
	_card_history.text = Units.render("\n".join(PackedStringArray(hist)))


# --- Garden planning -----------------------------------------------------------

func _build_garden_controls(b: Dictionary) -> void:
	for child in _card_garden_box.get_children():
		_card_garden_box.remove_child(child)
		child.queue_free()
	_bed_labels.clear()
	_bed_buttons.clear()
	_crop_ids = []
	for id in sim.crops():
		_crop_ids.append(str(id))
	_crop_ids.append("")
	_card_garden_box.add_child(_heading("Beds — tap a crop for each bed"))
	var beds: Array = b["garden"]["beds"]
	var bid := str(b["id"])
	for i in beds.size():
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(280, 0)
		l.add_theme_font_size_override("font_size", 12)
		_card_garden_box.add_child(l)
		_bed_labels.append(l)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 2)
		var group := ButtonGroup.new()
		var buttons: Array = []
		for id in _crop_ids:
			var btn := _button(str(sim.crops()[id]["label"]) if id != "" else "None")
			btn.toggle_mode = true
			btn.button_group = group
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 30)
			btn.add_theme_font_size_override("font_size", 12)
			btn.clip_text = true
			btn.pressed.connect(func(): sim.set_bed_plan(bid, i, id))
			row.add_child(btn)
			buttons.append(btn)
		_card_garden_box.add_child(row)
		_bed_buttons.append(buttons)
	var help := Label.new()
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.custom_minimum_size = Vector2(280, 0)
	help.add_theme_font_size_override("font_size", 11)
	var notes: Array[String] = []
	for id in sim.crops():
		var crop: Dictionary = sim.crops()[id]
		var w: Array = crop.get("plant_window", [])
		if w.size() == 2:
			notes.append("%s: sow %s–%s, ~%d days%s" % [crop["label"], _short_date(w[0]), _short_date(w[1]),
				int(crop.get("days_to_ready", 0)), ", frost kills it" if crop.get("frost_tender", false) else ""])
	help.text = "\n".join(PackedStringArray(notes))
	_card_garden_box.add_child(help)
	_card_garden_for = bid


func _short_date(pair: Array) -> String:
	return "%d %s" % [int(pair[1]), Clock.MONTH_NAMES[int(pair[0]) - 1].substr(0, 3)]


func _refresh_garden_controls(b: Dictionary) -> void:
	if _card_garden_for != str(b["id"]) or _bed_labels.size() != (b["garden"]["beds"] as Array).size():
		_build_garden_controls(b)
	if not _card_garden_box.visible:
		_card_garden_box.visible = true
	var area := float(sim.garden_settings().get("bed_area_m2", 12))
	var beds: Array = b["garden"]["beds"]
	for i in beds.size():
		var bed: Dictionary = beds[i]
		var plan := str(bed.get("plan", ""))
		var state := str(bed.get("state", "empty"))
		var text := "Bed %d · %s · " % [i + 1, Units.q("m2", area)]
		if state == "empty":
			if plan == "":
				text += "empty"
			elif sim.in_planting_window(plan):
				text += "empty — planting %s soon" % str(sim.crops()[plan]["label"]).to_lower()
			else:
				text += "empty — %s, waiting for sowing time" % str(sim.crops()[plan]["label"]).to_lower()
		else:
			var crop: Dictionary = sim.crops().get(str(bed.get("crop", "")), {})
			var label := str(crop.get("label", "crop"))
			if state == "ready":
				text += "%s ready to harvest" % label
			else:
				var days_left := ceili(float(int(bed["ready_at"]) - sim.clock.total_hours) / 24.0)
				text += "%s growing %d%%, ready in ~%d days" % [label, roundi(100.0 * sim.bed_growth(bed)), days_left]
			text += " · condition %d%%" % roundi(100.0 * float(bed.get("condition", 1.0)))
		if plan != "" and state != "empty" and plan != str(bed.get("crop", "")):
			text += "\n   next: %s" % str(sim.crops()[plan]["label"]).to_lower()
		_bed_labels[i].text = text
		var idx := _crop_ids.find(plan)
		var buttons: Array = _bed_buttons[i]
		for j in buttons.size():
			if (buttons[j] as Button).button_pressed != (j == idx):
				(buttons[j] as Button).set_pressed_no_signal(j == idx)


## First letter upper case, the rest as written ("ways to the water" -> "Ways to the water").
func _sentence_case(t: String) -> String:
	if t.is_empty():
		return t
	return t.substr(0, 1).to_upper() + t.substr(1)
