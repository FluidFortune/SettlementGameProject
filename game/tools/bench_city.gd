extends SceneTree
## Runs the city benchmark (expansions/los-angeles-today/la_bench.gd) and quits:
##   godot --path game -s res://tools/bench_city.gd -- city=la      (Los Angeles County)
##   godot --path game -s res://tools/bench_city.gd -- city=pdx     (Portland)
## In a window, not --headless: it measures the picture. The report is printed, copied to the clipboard and saved to
## user://bench_<time>.txt. (In the game: F9.)

func _initialize() -> void:
	var city := "la"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("city="):
			city = a.trim_prefix("city=")
	var path := "res://expansions/portland-today/portland.tscn" if city == "pdx" else "res://expansions/los-angeles-today/la.tscn"
	var s: Node3D = load(path).instantiate()
	s.set("save_path", "user://bench_scratch.json")
	root.add_child.call_deferred(s)
	_go.call_deferred(s)


func _go(s: Node3D) -> void:
	await process_frame
	await process_frame
	load("res://expansions/los-angeles-today/la_bench.gd").start(s, [], func(_report: String): quit())
