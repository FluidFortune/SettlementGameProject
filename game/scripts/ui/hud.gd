extends CanvasLayer
## On-screen panel: date and speed, household, stores, work, journal and
## save/load, plus a person card (click someone in the world or in the list).
## Reads everything from the simulation; holds no game state of its own.

signal follow_requested(person_id: String)
signal build_requested(structure_type: String)
signal units_changed
signal claim_edit_requested
signal bounds_toggled(on: bool)
signal land_preview(corners: Array)

const Simulation = preload("res://scripts/simulation/simulation.gd")
const Household = preload("res://scripts/simulation/household.gd")
const WorldData = preload("res://scripts/persistence/world_data.gd")
const Clock = preload("res://scripts/simulation/clock.gd")
const Units = preload("res://scripts/ui/units.gd")
const LOG_SHOWN := 7
const SPEED_LABELS := ["⏸", "Slow", "▶", "▶▶", "▶▶▶"]
const CONDITION_TEXT := {"well": "Well", "thirsty": "Thirsty", "hungry": "Hungry",
	"cold": "Cold", "sick": "Sick", "dead": "Deceased"}

var sim: Simulation

var _date_label: Label
var _panel: PanelContainer
var _panel_scroll: ScrollContainer
var _panel_body: VBoxContainer
var _collapse_button: Button
var panel_collapsed := false
var _speed_buttons: Array[Button] = []
var _people_box: VBoxContainer
var _people_buttons := {}
var _wellbeing_label: Label
var _wellbeing_bar: ProgressBar
var _labor_label: Label
var _queue_label: Label
var _stock_labels := {}
var _stock_bars := {}
var _action_buttons := {}
var _priority_checks := {}
var _priority_labels := {}
var _log_label: Label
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
var _money_label: Label
var _money_row: HBoxContainer
var _money_buttons := {}
var _animals_box: VBoxContainer
var _animal_buttons := {}
var _animal_list_key := ""
var _animal_checks := {}
var _land_label: Label
var _neighbors_box: VBoxContainer
var _neighbors_key := ""
var _neighbor_buttons := {}
var _neighbor_lines := {}
var _neighbor_trade := {}
var _request: PanelContainer
var _request_title: Label
var _request_text: Label
var _request_options: VBoxContainer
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
var _section_headers: Array = []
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


# --- Modals: pause the game while open, put it back after --------------------------

func _pause_for_modal() -> void:
	if _modal_speed < 0:
		_modal_speed = sim.speed
	sim.set_speed(0)


func _resume_after_modal() -> void:
	if _announce.visible or _request.visible or _deal.visible or (_land_deal != null and _land_deal.visible) \
			or (_states != null and _states.visible) or (_trade != null and _trade.visible):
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
	_request.visible = false
	add_child(_request)
	var box := _margin_box(_request)
	box.add_theme_constant_override("separation", 8)
	_request_title = Label.new()
	_request_title.add_theme_font_size_override("font_size", 22)
	_request_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_request_title.custom_minimum_size = Vector2(500, 0)
	box.add_child(_request_title)
	_request_text = Label.new()
	_request_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_request_text.custom_minimum_size = Vector2(500, 0)
	_request_text.add_theme_font_size_override("font_size", 16)
	box.add_child(_request_text)
	_request_options = VBoxContainer.new()
	_request_options.add_theme_constant_override("separation", 6)
	box.add_child(_request_options)


func _on_request(req: Dictionary) -> void:
	_request_queue.append(str(req["id"]))
	_pause_for_modal()
	if not _request.visible and not _announce.visible:
		_show_next_request()


func _show_pending_requests() -> void:
	for r in sim.requests:
		if str(r["status"]) == "pending" and not _request_queue.has(str(r["id"])) and str(r["id"]) != _request_current:
			_on_request(r)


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
	_request_text.text = Units.render(str(req["text"]))
	for child in _request_options.get_children():
		_request_options.remove_child(child)
		child.queue_free()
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
	_deal.visible = false
	add_child(_deal)
	var box := _margin_box(_deal)
	box.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.set_meta("deal_title", true)
	title.add_theme_font_size_override("font_size", 22)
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
		head.text = "The Hales give" if side == "give" else "The Hales get"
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
	_land_deal.visible = false
	add_child(_land_deal)
	var box := _margin_box(_land_deal)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Trade land"
	title.add_theme_font_size_override("font_size", 22)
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
var _trade_button: Button


func _build_trade() -> void:
	_trade = PanelContainer.new()
	_trade.theme = _panel_theme()
	_trade.visible = false
	add_child(_trade)
	var box := _margin_box(_trade)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Reed's"
	title.add_theme_font_size_override("font_size", 22)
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
	head.append("The %s' purse: %s" % [sim.household.plural(), sim.Money.dollars(int(sim.Money.purse(sim).get("cents", 0)))])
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
	_states.visible = false
	add_child(_states)
	var box := _margin_box(_states)
	box.add_theme_constant_override("separation", 6)
	var title := Label.new()
	title.text = "Saves"
	title.add_theme_font_size_override("font_size", 22)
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


# --- Announcements: a pop-up that pauses the game ---------------------------------

func _build_announce() -> void:
	_announce = PanelContainer.new()
	_announce.theme = _panel_theme()
	_announce.visible = false
	_announce.set_anchors_preset(Control.PRESET_CENTER)
	_announce.custom_minimum_size = Vector2(520, 0)
	_announce.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_announce.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(_announce)
	var box := _margin_box(_announce)
	box.add_theme_constant_override("separation", 10)
	_announce_title = Label.new()
	_announce_title.add_theme_font_size_override("font_size", 22)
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
	var hint := Label.new()
	hint.position = Vector2(16, 12)
	hint.text = "SETTLEMENT %s\n" % str(ProjectSettings.get_setting("application/config/version", "")) \
		+ "Scroll: zoom · Thumb wheel: rotate · Right-drag: orbit · Wheel-click drag: pan · WASD: move\n" \
		+ "Click a person or animal to see them · Space: pause · 1 slow · 2 normal · 3 fast · 4 fastest · Tab: panel"
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 4)
	add_child(hint)


func _panel_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 14
	return theme


func _build_panel() -> void:
	var panel := PanelContainer.new()
	_panel = panel
	panel.theme = _panel_theme()
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -340
	panel.offset_right = -10
	panel.offset_top = 10
	panel.offset_bottom = -10
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	add_child(panel)

	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	_panel_scroll = scroll
	var top := _margin_box(scroll)

	# Date and speed, and the button that folds the rest of the panel away.
	_date_label = Label.new()
	_date_label.add_theme_font_size_override("font_size", 17)
	top.add_child(_date_label)
	var box := top
	var speed_row := HBoxContainer.new()
	for i in SPEED_LABELS.size():
		var b := _button(SPEED_LABELS[i])
		b.toggle_mode = true
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = "Paused (Space)" if i == 0 else "%s: 1 game hour every %s s (key %d)" % [
			Simulation.SPEED_NAMES[i], Simulation.fmt(Simulation.SECONDS_PER_HOUR[i]), i]
		b.pressed.connect(sim.set_speed.bind(i))
		speed_row.add_child(b)
		_speed_buttons.append(b)
	_collapse_button = _button("Hide ▴")
	_collapse_button.add_theme_font_size_override("font_size", 12)
	_collapse_button.pressed.connect(func(): set_panel_collapsed(not panel_collapsed))
	speed_row.add_child(_collapse_button)
	box.add_child(speed_row)
	# Everything below the date and speed folds away together.
	_panel_body = VBoxContainer.new()
	_panel_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_panel_body.add_theme_constant_override("separation", 4)
	top.add_child(_panel_body)
	box = _panel_body

	# Household
	box.add_child(_heading("Household"))
	_people_box = VBoxContainer.new()
	_people_box.add_theme_constant_override("separation", 0)
	box.add_child(_people_box)
	_wellbeing_label = Label.new()
	box.add_child(_wellbeing_label)
	_wellbeing_bar = _bar()
	box.add_child(_wellbeing_bar)

	# Neighbors
	box.add_child(_heading("Neighbors"))
	_neighbors_box = VBoxContainer.new()
	_neighbors_box.add_theme_constant_override("separation", 0)
	box.add_child(_neighbors_box)

	# Animals
	box.add_child(_heading("Animals"))
	_animals_box = VBoxContainer.new()
	_animals_box.add_theme_constant_override("separation", 0)
	box.add_child(_animals_box)

	# Land
	box.add_child(_heading("Land"))
	_land_label = _wrapping_label(13)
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

	# Water
	box.add_child(_heading("Water"))
	_water_label = _wrapping_label(13)
	box.add_child(_water_label)

	# Stores
	box.add_child(_heading("Stores"))
	for r in Simulation.RESOURCES:
		var l := _wrapping_label(13)
		box.add_child(l)
		_stock_labels[r] = l
		var bar := _bar()
		box.add_child(bar)
		_stock_bars[r] = bar
	# Money from hay sold on the road (step 35), and the price the Hales ask.
	_money_label = _wrapping_label(13)
	box.add_child(_money_label)
	_money_row = HBoxContainer.new()
	var ml := Label.new()
	ml.text = "Hay to travellers"
	ml.add_theme_font_size_override("font_size", 12)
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

	# Priorities
	box.add_child(_heading("Household priorities"))
	for r in Simulation.RESOURCES:
		if r == "stone" or r == "salt":
			continue
		var row := HBoxContainer.new()
		var check := CheckBox.new()
		check.text = r.capitalize()
		check.focus_mode = Control.FOCUS_NONE
		check.custom_minimum_size = Vector2(92, 0)
		check.tooltip_text = "Let the household keep %s stocked on its own" % r
		check.toggled.connect(func(on: bool):
			var p: Dictionary = sim.priorities.get(r, {})
			sim.set_priority(r, on, float(p.get("days", 2))))
		row.add_child(check)
		_priority_checks[r] = check
		var less := _button("−")
		less.tooltip_text = "Keep less on hand"
		less.pressed.connect(func(): sim.step_priority_days(r, -1))
		row.add_child(less)
		var more := _button("+")
		more.tooltip_text = "Keep more on hand"
		more.pressed.connect(func(): sim.step_priority_days(r, 1))
		row.add_child(more)
		var l := Label.new()
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if r == "hay":
			# The hay line carries the most (the winter, the room, what's spare to trade): let it wrap.
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(150, 0)
		else:
			l.clip_text = true
		row.add_child(l)
		_priority_labels[r] = l
		box.add_child(row)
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

	# Work
	box.add_child(_heading("Work"))
	_labor_label = _wrapping_label(14)
	box.add_child(_labor_label)
	for id in sim.actions().keys():
		if sim.actions()[id].get("manual", true) == false:
			continue
		var b := _button("")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): sim.perform(id))
		box.add_child(b)
		_action_buttons[id] = b
	_queue_label = _wrapping_label(12)
	box.add_child(_queue_label)

	# Build
	box.add_child(_heading("Build"))
	for type_id in sim.structure_types:
		var t: Dictionary = sim.structure_types[type_id]
		if bool(t.get("others_only", false)):
			continue  # Reed's post and store, the schoolhouse: built by others, not from this list
		var b := _button("")
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var cost := "%s h work" % Simulation.fmt(float(t.get("labor_hours", 0)))
		var logs := float(t.get("timber_logs", 0))
		if logs > 0.0:
			var trees := ceili(logs / maxf(sim.expected_amount("fell_timber"), 1.0))
			cost += " + %s logs (%d tree%s)" % [Simulation.fmt(logs), trees, "" if trees == 1 else "s"]
		if float(t.get("stone_kg", 0)) > 0.0:
			cost += " + %s stone" % Units.q("kg", float(t["stone_kg"]))
		b.text = "%s   %s" % [t["label"], cost]
		var where := "It goes at the house." if str(t.get("attach", "")) == "home" else "Click, then choose where it goes."
		b.tooltip_text = "%s\n%s" % [Units.render(str(t.get("description", ""))), where]
		b.set_meta("tip", b.tooltip_text)
		b.pressed.connect(func(): build_requested.emit(type_id))
		box.add_child(b)
		_build_buttons[type_id] = b
	# Projects: the queue of everything staked out and not yet built.
	box.add_child(_heading("Projects"))
	_projects_note = _wrapping_label(12)
	box.add_child(_projects_note)
	_construction_box = VBoxContainer.new()
	box.add_child(_construction_box)

	# Journal
	box.add_child(_heading("Journal"))
	_log_label = Label.new()
	_log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_log_label.custom_minimum_size = Vector2(290, 0)
	_log_label.add_theme_font_size_override("font_size", 12)
	box.add_child(_log_label)

	# Game settings
	box.add_child(_heading("Game"))
	var units_row := HBoxContainer.new()
	var units_label := Label.new()
	units_label.text = "Units"
	units_row.add_child(units_label)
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
			_refresh()
			units_changed.emit())
		units_row.add_child(ub)
	box.add_child(units_row)

	# Save / load
	var save_row := HBoxContainer.new()
	var save_b := _button("Save")
	save_b.tooltip_text = "Save the game you're playing (it also saves itself each dawn and when you close it)"
	save_b.pressed.connect(func(): sim.save_game())
	var states_b := _button("Saves…")
	states_b.tooltip_text = "Save this moment under a name, or go back to an earlier one"
	states_b.pressed.connect(_open_states)
	_new_button = _button("New world")
	_new_button.pressed.connect(_on_new_world)
	for b in [save_b, states_b, _new_button]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		save_row.add_child(b)
	box.add_child(save_row)
	_make_collapsible(box)
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	set_panel_collapsed(bool(cfg.get_value("panel", "_collapsed", false)), false)


## Folds the whole panel up to the date and speed buttons (Tab), or opens it again.
## Remembered between games.
func set_panel_collapsed(on: bool, remember := true) -> void:
	panel_collapsed = on
	_panel_body.visible = not on
	_collapse_button.text = "Show ▾" if on else "Hide ▴"
	_collapse_button.tooltip_text = ("Open the panel again" if on else "Fold the panel up to see more of the valley") + " (Tab)"
	# Folded, the panel shrinks to fit what's left instead of running down the screen.
	_panel_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED if on else ScrollContainer.SCROLL_MODE_AUTO
	_panel.anchor_bottom = 0.0 if on else 1.0
	_panel.offset_top = 10.0
	_panel.offset_bottom = 10.0 if on else -10.0
	if remember:
		var c := ConfigFile.new()
		c.load(Units.SETTINGS_PATH)
		c.set_value("panel", "_collapsed", on)
		c.save(Units.SETTINGS_PATH)


func toggle_panel() -> void:
	set_panel_collapsed(not panel_collapsed)


## Folds or unfolds a panel section by its title (used by the screenshot tool).
func fold_section(title: String, folded: bool) -> void:
	for node in _section_headers:
		if str(node.get_meta("title", "")) == title:
			var body: Control = node.get_meta("body")
			if body.visible == folded:
				node.emit_signal("pressed")


## Turns each panel heading into a header you can click to fold its section
## away. Which sections are folded is remembered between games.
func _make_collapsible(box: VBoxContainer) -> void:
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	var children := box.get_children()
	var i := 0
	while i < children.size():
		var node: Node = children[i]
		if not (node is Label and node.has_meta("section")):
			i += 1
			continue
		var title := str(node.get_meta("section"))
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 4)
		var header := Button.new()
		header.flat = true
		header.focus_mode = Control.FOCUS_NONE
		header.alignment = HORIZONTAL_ALIGNMENT_LEFT
		header.add_theme_color_override("font_color", Color(0.75, 0.82, 0.6))
		header.add_theme_color_override("font_hover_color", Color(0.9, 0.95, 0.75))
		header.add_theme_font_size_override("font_size", 12)
		header.tooltip_text = "Click to fold or unfold this section"
		var idx := node.get_index()
		box.remove_child(node)
		node.queue_free()
		box.add_child(header)
		box.move_child(header, idx)
		header.set_meta("title", title)
		header.set_meta("body", body)
		_section_headers.append(header)
		box.add_child(body)
		box.move_child(body, idx + 1)
		var j := i + 1
		while j < children.size() and not (children[j] is Label and children[j].has_meta("section")):
			children[j].reparent(body, false)
			j += 1
		var open := not bool(cfg.get_value("panel", title, false))
		body.visible = open
		header.text = ("▾ " if open else "▸ ") + title.to_upper()
		header.pressed.connect(func():
			body.visible = not body.visible
			header.text = ("▾ " if body.visible else "▸ ") + title.to_upper()
			var c := ConfigFile.new()
			c.load(Units.SETTINGS_PATH)
			c.set_value("panel", title, not body.visible)
			c.save(Units.SETTINGS_PATH))
		i = j


func _build_card() -> void:
	_card = PanelContainer.new()
	_card.theme = _panel_theme()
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
		box.add_child(l)
		_card_bar_labels[key] = l
		var bar := _bar()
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
	_card_history.add_theme_font_size_override("font_size", 12)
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
		var b := _button("")
		b.flat = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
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
	bar.custom_minimum_size = Vector2(0, 8)
	bar.max_value = 100.0
	return bar


func _heading(text: String) -> Label:
	var l := Label.new()
	l.set_meta("section", text)
	l.text = text.to_upper()
	l.add_theme_color_override("font_color", Color(0.75, 0.82, 0.6))
	l.add_theme_font_size_override("font_size", 12)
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
	sim.save_state("Before a new world", "before")
	sim.new_world()
	sim.save_game(true)


# --- Refresh ---------------------------------------------------------------

func _refresh() -> void:
	if sim.clock == null:
		return
	_stale = false
	_refresh_wait = REFRESH_EVERY
	var c := sim.clock
	var wx := Units.render(sim.weather_text())
	_date_label.text = "%s  ·  %s\n%s%s" % [c.time_text(), c.date_text(), c.season().capitalize(), ("  ·  " + wx) if wx != "" else ""]
	if c.hour < 6 or c.hour >= 20:
		_date_label.text += "  ·  " + Clock.moon_phase_name(c.moon_phase())
	if sim.snow_cm() >= 1.0:
		_date_label.text += "\nSnow on the ground: %s" % Units.q("cm", sim.snow_cm())
	var ck := Units.render(sim.creek_text())
	if ck != "":
		_date_label.text += "\n" + ck
	for i in _speed_buttons.size():
		_speed_buttons[i].button_pressed = sim.speed == i

	var hh := sim.household
	for m in hh.members:
		var b: Button = _people_buttons.get(str(m["id"]))
		if b:
			var flag := ""
			if Household.is_alive(m) and m["condition"] != "well":
				flag = "  [%s]" % CONDITION_TEXT.get(m["condition"], "")
			b.text = ("✝ " if not Household.is_alive(m) else "") + sim.person_summary(m) + flag
	_wellbeing_label.text = "Household morale  %d / 100" % roundi(hh.wellbeing)
	_wellbeing_bar.value = hh.wellbeing

	for r in Simulation.RESOURCES:
		var have := float(sim.stock[r])
		var cap := sim.capacity(r)
		var unit: String = Simulation.UNITS[r]
		var days := sim.days_of_supply(r)
		var days_text := "" if is_inf(days) else "  ·  %s days" % Simulation.fmt(days)
		var warn := "  EMPTY" if sim.shortages.get(r, false) else ""
		var detail := "uses %s/day" % Units.q(unit, sim.daily_use(r))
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
			detail = ("%s · %s" % [detail, where]) if sim.daily_use("hay") > 0.0 else "%s · the cow is out at pasture" % where
			var ho: Dictionary = sim.hay_outlook()
			if not ho.is_empty():
				detail += (" · won't last the winter: %d days short" % int(ho["short_days"])) if int(ho["short_days"]) > 0 else " · enough to the spring grass"
		if r == "salt":
			detail = "for curing meat (%s per %s)" % [Units.q("kg", 1.0), Units.q("kg", 10.0)]
		if r == "water" and sim.rain_caught_today >= 1.0:
			detail += " · rain barrel caught %s today" % Units.q("L", sim.rain_caught_today)
		if r == "food" and have > 0.5:
			detail = "%s\n   %s · spoiling ~%s/day" % [detail, Units.render(sim.food_breakdown()), Units.q("kg", sim.spoilage_per_day())]
			detail += "\n   scraps for the pigs %s · compost heap %s, %s ready" % [Units.q("kg", sim.scraps_kg), Units.q("kg", float(sim.compost.get("fresh_kg", 0.0))), Units.q("kg", float(sim.compost.get("ready_kg", 0.0)))]
			if sim.cellar_capacity() > 0.0:
				detail += "\n   in the root cellar: %s of %s" % [Units.num(Units.to_display("kg", sim.food_in_cellar())), Units.q("kg", sim.cellar_capacity())]
			elif sim.clock.season() == "winter" and (sim.food_lots.has("potatoes") or sim.food_lots.has("turnips")):
				detail += "\n   roots freezing in the house (no cellar)"
		_stock_labels[r].text = "%s  %s / %s %s%s%s\n   %s" % [
			r.capitalize(), Units.num(Units.to_display(unit, have)), Units.num(Units.to_display(unit, cap)), Units.label(unit), days_text, warn, detail]
		_stock_bars[r].value = 100.0 * have / cap if cap > 0.0 else 0.0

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
		b.text = "%s   %s h  →  %s+%s %s" % [action["label"], Simulation.fmt(float(action["hours"])),
			approx, Units.num(Units.to_display(unit, sim.expected_amount(id))), Units.label(unit)]
		if str(action.get("kind", "")) == "hunt":
			b.text = "%s   %s h  →  maybe a deer (%s)" % [action["label"], Simulation.fmt(float(action["hours"])), Units.q("kg", float(action.get("amount", 25)))]
		var reason := sim.why_not(id)
		b.disabled = reason != ""
		b.tooltip_text = reason if reason != "" else "Ask for an extra trip: %s" % str(action["label"]).to_lower()
	_queue_label.text = _queue_text()
	_refresh_construction()
	for type_id in _build_buttons:
		var why := sim.why_not_build(type_id)
		_build_buttons[type_id].disabled = why != ""
		_build_buttons[type_id].tooltip_text = why if why != "" else str(_build_buttons[type_id].get_meta("tip", ""))
		var tt: Dictionary = sim.structure_types.get(type_id, {})
		_build_buttons[type_id].visible = not (why != "" and (tt.has("requires_knowledge") or (tt.has("available_from_year") and sim.clock.year < int(tt["available_from_year"]))))

	_garden_check.set_pressed_no_signal(bool(sim.priorities.get("garden", {}).get("enabled", false)))
	for key in _animal_checks:
		_animal_checks[key].set_pressed_no_signal(bool(sim.priorities.get(key, {}).get("enabled", false)))
	_refresh_animals()
	_refresh_land()
	_refresh_neighbors()
	_refresh_water()
	var mlines: Array = sim.Money.lines(sim)
	_money_label.visible = not mlines.is_empty()
	_money_label.text = Units.render("\n".join(PackedStringArray(mlines)))
	_trade_button.visible = sim.Trader.open(sim)
	_trade_button.text = "Trade at Reed's store…" if sim.Trader.has_store(sim) else "Trade at Reed's…"
	var pol := str(sim.Money.purse(sim).get("policy", ""))
	_money_row.visible = pol != ""
	for k in _money_buttons:
		_money_buttons[k].set_pressed_no_signal(k == pol)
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
				winter = "; the cow is fed hay about %d days a winter" % sim.winter_feed_days()
				var want: float = float(p.get("days", 0)) * sim.planning_use(r)
				if want > sim.capacity(r) + 1.0 and not fill:
					winter += "; held to the %s there's room for: build a hay rick for more" % Units.q("kg", sim.capacity(r))
				var spare := sim.hay_spare()
				if spare >= 50.0:
					# hay_spare counts what's needed to the grass while they're on hay, else the whole coming winter.
					winter += "; %s spare to trade (beyond %s)" % [Units.q("kg", spare), "what's needed to the grass" if sim.daily_use("hay") > 0.0 else "the coming winter"]
			text += " (%s%s)" % [Units.q(Simulation.UNITS[r], sim.priority_target(r)), winter]
		else:
			text = "off — you decide"
		_priority_labels[r].text = text
		_priority_labels[r].tooltip_text = text

	var shown := sim.log_lines.slice(maxi(sim.log_lines.size() - LOG_SHOWN, 0))
	shown.reverse()
	_log_label.text = Units.render("\n".join(PackedStringArray(shown)))

	_refresh_card()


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
	_projects_note.text = "Nothing staked out. Choose something under Build." if sites.is_empty() else "Worked in this order, when the day's needs are met. ▲ ▼ to reorder."
	var ids := sites.map(func(b): return str(b["id"]))
	for id in _construction_rows.keys():
		if not ids.has(id):
			_construction_rows[id]["box"].queue_free()
			_construction_rows.erase(id)
	var idx := 0
	for b in sites:
		var id := str(b["id"])
		if not _construction_rows.has(id):
			var rbox := VBoxContainer.new()
			rbox.add_theme_constant_override("separation", 2)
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
			var row := {"box": rbox, "label": l, "bar": bar, "button": btn, "pause": pause, "up": up, "down": down, "armed": false}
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
			_construction_box.add_child(rbox)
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
	if _card_kind == "building":
		_refresh_building_card()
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
		if m.has("illness"):
			info += " (the flux)"
		if neighbour:
			pass
		elif labor > 0.0:
			info += "\nWork today: %s of %s h" % [Simulation.fmt(float(m["labor_used_today"])), Simulation.fmt(labor)]
		else:
			info += "\nToo young to work"
		var ol: String = sim.Money.outlook(m)
		if ol != "" and not neighbour:
			info += "\n" + ol
	else:
		var died: Dictionary = m.get("died", {})
		info = "%s\nDied %s, %s, aged %d" % [born_text,
			Clock.format_date(int(died.get("year", 0)), int(died.get("month", 1)), int(died.get("day", 1))),
			Simulation.DEATH_CAUSE_TEXT.get(str(died.get("cause", "")), ""), Household.age_of(m, c)]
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
	var ill := sim.household.living().filter(func(m): return m.has("illness"))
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


func _refresh_neighbors() -> void:
	if _staying_label == null:
		_staying_label = _wrapping_label(12)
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
		if sim.neighbors.is_empty():
			var l := Label.new()
			l.text = "None yet. The Hales are alone in the valley." if _staying_text() == "" else ""
			l.add_theme_font_size_override("font_size", 13)
			_neighbors_box.add_child(l)
		for n in sim.neighbors:
			var head := _wrapping_label(13)
			_neighbors_box.add_child(head)
			_neighbor_lines[str(n["id"])] = head
			for m in n["members"]:
				var b := _button("")
				b.flat = true
				b.alignment = HORIZONTAL_ALIGNMENT_LEFT
				b.clip_text = true
				b.pressed.connect(show_person.bind(str(m["id"])))
				_neighbors_box.add_child(b)
				_neighbor_buttons[str(m["id"])] = b
			var trade := _wrapping_label(12)
			_neighbors_box.add_child(trade)
			_neighbor_trade[str(n["id"])] = trade
			if n.has("left"):
				continue
			if str(n.get("kind", "")) == "trader":
				var tb := _button("Trade at Reed's…")
				tb.pressed.connect(_open_trade)
				_neighbors_box.add_child(tb)
				continue
			var deal := _button("Make a deal with the %s…" % sim.Settlers.plural(n))
			deal.pressed.connect(_open_deal.bind(str(n["id"])))
			_neighbors_box.add_child(deal)
			var ask := _button("Ask the %s for food…" % sim.Settlers.plural(n))
			ask.tooltip_text = "Opens a deal: food from them, paid in your work. Change it before you ask."
			ask.pressed.connect(_ask_for_food.bind(str(n["id"])))
			ask.visible = false  # only when the Hales are running short
			_neighbors_box.add_child(ask)
			_neighbor_ask[str(n["id"])] = ask
	for n in sim.neighbors:
		var head: Label = _neighbor_lines.get(str(n["id"]))
		if head:
			var cab: Dictionary = {}
			for bld in n["buildings"]:
				if str(bld.get("type", "")) in ["log_cabin", "trading_post"]:
					cab = bld
			var state := "camped on their claim"
			if str(n.get("lodging", "")) != "":
				var lb: Dictionary = sim.find_building(str(n["lodging"]))
				state = "wintering in the %s' %s (leased)" % [sim.household.plural(), str(lb.get("name", "old cabin")).to_lower()]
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
			var short: Dictionary = n.get("short", {})
			var worry := ""
			if not short.is_empty():
				worry = "  ·  short of " + ", ".join(PackedStringArray(short.keys()))
			var ab: Button = _neighbor_ask.get(str(n["id"]))
			if ab:
				ab.visible = sim.Exchange.hales_short_of_food(sim) and not n.has("left")
			var tl: Label = _neighbor_trade.get(str(n["id"]))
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
				var recent: Array = sim.Exchange.recent_ledger(sim, str(n["id"]), 3)
				if not recent.is_empty():
					lines.append("Lately: " + "; ".join(PackedStringArray(recent)))
				tl.text = Units.render("\n".join(PackedStringArray(lines)))
			head.text = Units.render("The %s · arrived %s · %s%s\n%s · food %s · water %s%s" % [sim.Settlers.plural(n), str(n["arrived"]),
				("claim " + Simulation.tok("land", sim.claim_area_m2(claim))) if not claim.is_empty() else "no claim yet", "", state,
				Simulation.tok("kg", float(st.get("food", 0))), Simulation.tok("L", float(st.get("water", 0))), worry])
			if str(n.get("kind", "")) == "trader":
				var p: Dictionary = sim.Trader.post(sim)
				var where := "trading from his wagon while his post goes up"
				if not cab.is_empty() and str(cab.get("status", "")) != "complete":
					where = "building his trading post (%d%%), trading from his wagon" % roundi(100.0 * float(cab["construction"]["labor_done"]) / maxf(float(cab["construction"]["labor_needed"]), 1.0))
				if not p.is_empty():
					where = "keeping %s on the road" % str(p.get("name", "his post"))
				head.text = Units.render("Jonas Reed, trader · settled %s · %s\n%s · coin %s" % [str(n["arrived"]), ("lot " + Simulation.tok("land", sim.claim_area_m2(claim))) if not claim.is_empty() else "no lot", where, sim.Money.dollars(int(st.get("coin", 0)))])
			elif str(n.get("trade", "")) != "":
				head.text = head.text.replace("The %s ·" % sim.Settlers.plural(n), "The %s (%s) ·" % [sim.Settlers.plural(n), str(n["trade"])])
			if n.has("left"):
				head.text = "The %s · arrived %s · left the valley %s. %s. Their cabin stands empty." % [sim.Settlers.plural(n), str(n["arrived"]), str(n["left"]), str(n.get("left_why", ""))]
		for m in n["members"]:
			var b: Button = _neighbor_buttons.get(str(m["id"]))
			if b:
				var alive := Household.is_alive(m)
				b.text = ("✝ " if not alive else "") + "%s, %d · %s" % [m["name"], Household.age_of(m, sim.clock), str(m.get("activity", ""))] + ("  [the flux]" if m.has("illness") else "")
				b.tooltip_text = b.text


func _refresh_land() -> void:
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
	for line in sim.Township.land_lines(sim) + sim.School.land_lines(sim) + sim.Trader.lines(sim):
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
	var living := _animal_lines()
	var key := ",".join(PackedStringArray(living.map(func(a): return str(a["id"]))))
	if key != _animal_list_key:
		_animal_list_key = key
		for child in _animals_box.get_children():
			_animals_box.remove_child(child)
			child.queue_free()
		_animal_buttons.clear()
		for a in living:
			var b := _button("")
			b.flat = true
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.clip_text = true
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
			if group.size() > 1:
				var total := 0.0
				for g in group:
					total += float(g.get("weight_kg", 0))
				b.text = Units.render("%s's litter: %d young pigs, ~%s each (%s)" % [_mother_name(a), group.size(),
					Simulation.tok("kg", total / group.size()), str(a.get("role", ""))]) + flag
			else:
				b.text = Units.render(sim.animal_summary(a)) + flag
			b.tooltip_text = b.text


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
			lines.append("%s%s" % ["Sow" if sex == "female" and str(a.get("role", "")) == "breeding" else ("Gilt" if sex == "female" else "Barrow"), (", " + age) if age != "" else ""])
		"chickens":
			lines.append("The flock: %d hens, %d rooster%s%s" % [int(a.get("hens", 0)), int(a.get("roosters", 0)),
				"" if int(a.get("roosters", 0)) == 1 else "s", (", %d chicks" % int(a["chicks"])) if int(a.get("chicks", 0)) > 0 else ""])
	if alive:
		var housed := sim.is_housed(sp)
		var shelter := sim.has_shelter(sp)
		match sp:
			"cow":
				lines.append("Now: " + ("in the barn" if housed and shelter else ("kept in by the house, fed hay" if housed else "out at pasture")))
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
	if complete and sim.terrain:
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
