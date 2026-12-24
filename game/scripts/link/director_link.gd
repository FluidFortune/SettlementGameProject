extends Node
## The link between the director and a language model (step 56). Experimental, and off unless turned on.
##
## Owner, 24 Dec 2026: "So could we have the director in the game then give an experimental option to link to Ollama
## to have it talk to the language model of our choice? I'm thinking a 4B model well-tuned would be a good
## supplementary piece."
##
## This is outside the simulation, which knows nothing of it. When the director has looked and set an opening to come
## forward (sim.director_looked), the link sends Ollama, on the same machine, the valley so far, the household, and the
## openings the rules found; the model answers with one of them, a reason, and how the matter might be put to the
## family. Ollama holds the reply to that form (a JSON schema whose pick is one of the ids offered). The answer goes
## to Director.advise(), which takes it only if it is one of that look's openings and the opening hasn't come forward
## yet, and writes it into the save. No answer in time, or a bad one: the rules' choice stands, and the look says so.
## The game never waits on the model: an opening is held a few game days for an answer at most (Director.hold).
##
## Ollama's API (docs.ollama.com): GET /api/tags lists the models on the machine; POST /api/chat with "stream": false
## and "format": <schema> returns {"message": {"content": "<the JSON asked for>"}}.

const Units = preload("res://scripts/ui/units.gd")

const SECTION := "director_link"
const DEFAULT_ADDRESS := "http://localhost:11434"
const INSTRUCTIONS := "You are the director of Settlement, a game about one household in a mountain valley in the 1820s. " \
	+ "Each week the game's rules find the paths that are open to the household. You choose which one is put to the family next, and say how it is put. " \
	+ "Choose only from the list of open paths, by its id. Use only the people and facts you are given: invent no person, number or event. " \
	+ "Weigh what the household needs, what the valley has become, and what it has been through lately. " \
	+ "The words are spoken at the family's door by whoever brings the matter: two to four sentences in the plain speech of the 1820s countryside, " \
	+ "with no modern terms, and without naming terms or prices (the game states those itself)."

## The panel listens to this: something to show has changed.
signal status_changed

var sim
var enabled := false
var address := DEFAULT_ADDRESS
var model := ""
var timeout_s := 20.0
var temperature := 0.4

## One line for the panel: what the link last did.
var status := "Off."
## The models the server last reported.
var models: Array = []
## The last trial (try_now): what the model would have chosen and said, applied to nothing.
var trial: Dictionary = {}

var _chat: HTTPRequest
var _tags: HTTPRequest
var _asking := ""  # the look being asked about; "trial" for a trial
var _asked_at := 0


func _ready() -> void:
	_chat = HTTPRequest.new()
	_chat.name = "Chat"
	add_child(_chat)
	_chat.request_completed.connect(_on_chat)
	_tags = HTTPRequest.new()
	_tags.name = "Tags"
	_tags.timeout = 5.0
	add_child(_tags)
	_tags.request_completed.connect(_on_tags)
	load_settings()
	if sim != null:
		sim.director_looked.connect(_on_looked)
		sim.world_loaded.connect(_on_loaded)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(Units.SETTINGS_PATH) == OK:
		enabled = bool(cfg.get_value(SECTION, "enabled", false))
		address = str(cfg.get_value(SECTION, "address", DEFAULT_ADDRESS))
		model = str(cfg.get_value(SECTION, "model", ""))
	status = _idle_text()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Units.SETTINGS_PATH)
	cfg.set_value(SECTION, "enabled", enabled)
	cfg.set_value(SECTION, "address", address)
	cfg.set_value(SECTION, "model", model)
	cfg.save(Units.SETTINGS_PATH)


func set_enabled(on: bool) -> void:
	enabled = on
	save_settings()
	status = _idle_text()
	status_changed.emit()
	if enabled:
		_on_loaded()  # a look may be waiting already


func set_address(a: String) -> void:
	a = a.strip_edges().trim_suffix("/")
	address = a if a != "" else DEFAULT_ADDRESS
	save_settings()


func set_model(m: String) -> void:
	model = m.strip_edges()
	save_settings()
	status = _idle_text()
	status_changed.emit()


func _idle_text() -> String:
	if not enabled:
		return "Off. The director goes by its rules."
	if model == "":
		return "On, but no model is named: the director goes by its rules."
	return "On: %s at %s is asked each time the director looks." % [model, address]


# --- Finding the server and its models ------------------------------------------------------

## Asks the server which models it has: the test of the link.
func find_models() -> void:
	if _tags.get_http_client_status() != HTTPClient.STATUS_DISCONNECTED:
		_tags.cancel_request()
	status = "Asking %s…" % address
	status_changed.emit()
	if _tags.request(address + "/api/tags") != OK:
		status = "Couldn't ask %s: is the address right?" % address
		status_changed.emit()


func _on_tags(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	models = []
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		status = "No answer from %s (%s). Is Ollama running?" % [address, _why(result, code)]
		status_changed.emit()
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if data is Dictionary:
		for m in (data as Dictionary).get("models", []):
			if m is Dictionary and str(m.get("name", "")) != "":
				models.append(str(m["name"]))
	if models.is_empty():
		status = "Ollama answers at %s, but it has no models yet." % address
	else:
		status = "Ollama answers at %s: %d model%s." % [address, models.size(), "" if models.size() == 1 else "s"]
	status_changed.emit()


# --- Asking about a look ---------------------------------------------------------------------

func _on_loaded() -> void:
	# A game just loaded, or the link just turned on: a look may be waiting with nobody asked.
	if sim == null or not enabled or model == "":
		return
	var e: Dictionary = sim.Director.waiting(sim)
	if not e.is_empty() and not e.has("advice"):
		_on_looked(e)


func _on_looked(look: Dictionary) -> void:
	if not enabled or model == "" or _asking != "":
		return
	_asking = str(look["id"])
	_asked_at = Time.get_ticks_msec()
	sim.Director.hold(sim, _asking)
	_chat.timeout = timeout_s
	var err := _chat.request(address + "/api/chat", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(body_for(look["open"])))
	if err != OK:
		_no_answer("couldn't send the question")
		return
	status = "Asking %s which of %d open paths comes next…" % [model, (look["open"] as Array).size()]
	status_changed.emit()


## Asks the model what it would choose today, and applies it to nothing: to hear its voice before turning it loose.
func try_now() -> void:
	if sim == null or model == "" or _asking != "":
		if model == "":
			status = "Name a model first."
			status_changed.emit()
		return
	var open: Array = sim.Director.candidates(sim)
	var waiting: Dictionary = sim.Director.waiting(sim)
	if open.is_empty() and not waiting.is_empty():
		open = waiting["open"]
	if open.is_empty():
		status = "Nothing is open to the household today, so there is nothing to ask about."
		status_changed.emit()
		return
	_asking = "trial"
	_asked_at = Time.get_ticks_msec()
	trial = {}
	_chat.timeout = timeout_s
	if _chat.request(address + "/api/chat", PackedStringArray(["Content-Type: application/json"]), HTTPClient.METHOD_POST, JSON.stringify(body_for(open))) != OK:
		_asking = ""
		status = "Couldn't ask %s: is the address right?" % address
	else:
		status = "Trying %s on today's %d open path%s…" % [model, open.size(), "" if open.size() == 1 else "s"]
	status_changed.emit()


func _on_chat(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var ms := Time.get_ticks_msec() - _asked_at
	var look := _asking
	if look == "":
		return
	if result != HTTPRequest.RESULT_SUCCESS or code != 200:
		_no_answer(_why(result, code))
		return
	var reply := read_reply(body.get_string_from_utf8())
	if reply.is_empty():
		_no_answer("an answer that couldn't be read")
		return
	_asking = ""
	if look == "trial":
		trial = reply
		trial["ms"] = ms
		status = "%s would choose “%s” (%.1f s): %s" % [model, _title_of(str(reply["pick"])), ms / 1000.0, str(reply["why"])]
		status_changed.emit()
		return
	var st: String = sim.Director.advise(sim, look, str(reply["pick"]), model, str(reply["why"]), str(reply["words"]))
	sim.Director.note(sim, look, model, ms)
	match st:
		"taken":
			status = "%s chose “%s” over the rules' choice (%.1f s)." % [model, _title_of(str(reply["pick"])), ms / 1000.0]
		"same":
			status = "%s chose “%s”, as the rules did (%.1f s)." % [model, _title_of(str(reply["pick"])), ms / 1000.0]
		"late":
			status = "%s answered after the matter had come forward (%.1f s): the rules' choice stood." % [model, ms / 1000.0]
		_:
			sim.Director.release(sim, look)
			status = "%s named a path that wasn't open: the rules' choice stands." % model
	sim.changed.emit()
	status_changed.emit()


func _no_answer(why: String) -> void:
	var look := _asking
	_asking = ""
	if look != "trial" and look != "" and sim != null:
		sim.Director.note(sim, look, model, Time.get_ticks_msec() - _asked_at, why)
		sim.Director.release(sim, look)
		sim.changed.emit()
	status = "No answer from %s (%s): the rules' choice stands." % [model, why]
	status_changed.emit()


func _why(result: int, code: int) -> String:
	match result:
		HTTPRequest.RESULT_TIMEOUT:
			return "nothing in %d seconds" % roundi(timeout_s)
		HTTPRequest.RESULT_CANT_CONNECT, HTTPRequest.RESULT_CANT_RESOLVE, HTTPRequest.RESULT_CONNECTION_ERROR:
			return "nothing is listening there"
		HTTPRequest.RESULT_SUCCESS:
			return "it answered %d" % code + (": is that model on this machine?" if code == 404 else "")
	return "the connection failed"


func _title_of(id: String) -> String:
	for e in sim.director.get("log", []):
		for o in e["open"]:
			if str(o["id"]) == id:
				return str(o["title"])
	for o in sim.Director.candidates(sim):
		if str(o["id"]) == id:
			return str(o["title"])
	return id


# --- What is sent, and what comes back -------------------------------------------------------------

## The body of the request to /api/chat for these open paths ([{id, title, why, …}]).
func body_for(open: Array) -> Dictionary:
	var ids: Array = open.map(func(o): return str(o["id"]))
	return {
		"model": model,
		"stream": false,
		"format": {"type": "object", "properties": {"pick": {"type": "string", "enum": ids}, "why": {"type": "string"}, "words": {"type": "string"}}, "required": ["pick", "why", "words"]},
		"options": {"temperature": temperature, "num_ctx": 4096, "num_predict": 320},
		"keep_alive": "10m",
		"messages": [{"role": "system", "content": INSTRUCTIONS}, {"role": "user", "content": brief(open)}],
	}


## What the model is told: the valley so far, the household, what has happened lately, the director's last
## choices, and the paths open now. Facts only, all of them from the save.
func brief(open: Array) -> String:
	var t := "TODAY: %s.\n\nTHE VALLEY SO FAR\n" % sim.clock.date_text()
	for kind in sim.Traits.read(sim):
		var lines: Array = kind["lines"]
		if lines.is_empty():
			continue
		t += "%s:\n" % str(kind["title"])
		for l in lines:
			t += "- %s%s\n" % [("%s: " % str(l["date"])) if str(l["date"]) != "" else "", Units.render(str(l["text"]))]
	t += "\nTHE HOUSEHOLD\n"
	var people: Array = []
	for m in sim.household.living():
		people.append("%s, %d" % [str(m.get("name", "?")), sim.Household.age_of(m, sim.clock)])
	t += "- The %s: %s.\n" % [sim.household.plural(), "; ".join(PackedStringArray(people))]
	# The same figures as the panel's gauges (firewood at the winter's burn).
	t += "- In the house: food for %s, firewood for %s, hay %s, coin %s.\n" % [_days(sim.gauge_days("food")), _days(sim.gauge_days("firewood")),
		Units.render(sim.tok("kg", float(sim.stock.get("hay", 0.0)))), sim.Money.dollars(int(sim.purse.get("cents", 0)))]
	for l in sim.Director.Openings.arrangement_lines(sim):
		t += "- %s\n" % Units.render(str(l))
	if not sim.chronicle.is_empty():
		t += "\nLATELY\n"
		for c in sim.chronicle.slice(maxi(sim.chronicle.size() - 8, 0)):
			t += "- %s: %s\n" % [str(c["date"]), Units.render(str(c["text"]))]
	var past: Array = sim.Director.lines(sim, 4)
	if past.size() > 1:
		t += "\nTHE DIRECTOR'S LAST CHOICES\n"
		for i in range(1, past.size()):
			t += "- %s\n" % Units.render(str(past[i]))
	t += "\nOPEN NOW\n"
	for o in open:
		t += "- id: %s | %s | %s\n" % [str(o["id"]), str(o["title"]), Units.render(str(o["why"]))]
	t += "\nChoose one id from OPEN NOW. Give your reason in one sentence, and the words spoken at the door."
	return sim.our(t)


static func _days(d: float) -> String:
	return "a long while" if is_inf(d) or is_nan(d) else "%d days" % roundi(d)


## The model's reply, from the body of the response: {pick, why, words}, or {} if it can't be read.
static func read_reply(text: String) -> Dictionary:
	var data = JSON.parse_string(text)
	if not (data is Dictionary):
		return {}
	var content := str(((data as Dictionary).get("message", {}) as Dictionary).get("content", "")) if (data as Dictionary).get("message", {}) is Dictionary else ""
	var a := content.find("{")
	var b := content.rfind("}")
	if a < 0 or b <= a:
		return {}
	var reply = JSON.parse_string(content.substr(a, b - a + 1))
	if not (reply is Dictionary) or str((reply as Dictionary).get("pick", "")) == "":
		return {}
	return {"pick": str(reply["pick"]), "why": str(reply.get("why", "")), "words": str(reply.get("words", ""))}
