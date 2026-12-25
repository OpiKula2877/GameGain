extends SceneTree
## Vyfotí scény miniher v typických chvílích, bez telefonů.
## godot --path . -s testy/ukazka_miniher.gd -- --snimky=slozka [--jen=serif] [--obsazeni=zdenda,kapr]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := Main.option(args, "snimky", "build/ukazka")
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1600, 900)
	await process_frame
	var only := Main.option(args, "jen", "")
	var cast: Array[String] = []
	cast.assign(Main.option(args, "obsazeni", "pepa,bob").split(","))
	for id in MinigameRegistry.ids():
		if only != "" and id != only:
			continue
		var started := Time.get_ticks_msec()
		var scene: SceneScreen = MinigameRegistry.pc_screen(id)
		scene.set_cast(cast, ["Hráč Jedna", "Hráč Dva"] as Array[String])
		root.add_child(scene)
		print("%s: stavba %d ms" % [id, Time.get_ticks_msec() - started])
		var i := 0
		for step: Array in _steps(id):
			scene.show_view(step[0])
			await create_timer(step[1]).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [dir, id, i], 0.92)
			i += 1
		print("%s: snímků za sekundu %d" % [id, Engine.get_frames_per_second()])
		scene.queue_free()
		await process_frame
	quit()


## Pohledy a kolik sekund po každém počkat na snímek.
func _steps(id: String) -> Array:
	match id:
		"serif":
			var v := {phase = "cekani", round = 1, cue = {}, score = [1, 1], need = 3, message = ""}
			return [[v, 1.5],
				[v.merged({phase = "falesny", cue = {id = 1, text = "TED BUNDY", green = false}}, true), 0.4],
				[v.merged({phase = "pravy", cue = {id = 2, text = "TEĎ", green = true}}, true), 0.4],
				[v.merged({phase = "vyhodnoceni", score = [2, 1], message = "212 ms proti 305 ms"}, true), 0.12],
				[v.merged({phase = "vyhodnoceni", score = [2, 1], message = "212 ms proti 305 ms"}, true), 1.0]]
		"pretahovana":
			var v := {pos = 0.0, left = 20.0, ready_in = 1.0, over = false}
			return [[v, 1.5], [v.merged({pos = 45.0, left = 12.0, ready_in = 0.0}, true), 0.7],
				[v.merged({pos = 100.0, left = 6.0, ready_in = 0.0, over = true}, true), 0.35],
				[v.merged({pos = 100.0, left = 6.0, ready_in = 0.0, over = true}, true), 1.0]]
		"minove_pole":
			var v := {phase = "kladeni", left = 20.0, scores = [0, 0], done = [false, false], hit = [-1, -1],
					opened_0 = [], opened_1 = [], placed = [2, 3]}
			var s := v.merged({phase = "hledani", scores = [5, 3], opened_0 = [0, 1, 5, 10, 12], opened_1 = [2, 3, 7]}, true)
			var b := s.merged({hit = [-1, 9], scores = [5, 0], done = [false, true]}, true)
			return [[v, 1.5], [s, 1.0], [b, 0.2], [b.merged({phase = "odhaleni", done = [true, true],
					mines_0 = [9, 4, 15], mines_1 = [2, 7, 14]}, true), 1.0]]
		"telepatie":
			var v := {phase = "otazka", q = "Co by Huliva řekl policajtovi při silniční kontrole?", index = 2, matches = 1, left = 9.0,
					options = ["Dobrý den, pane učiteli", "To není moje, to je kapra", "Jaká silnice?", "Máte něco k jídlu?"],
					answered = [true, false]}
			return [[v, 1.5], [v.merged({phase = "odhaleni", choices = [2, 2], matches = 2}, true), 0.5],
				[v, 0.3], [v.merged({phase = "odhaleni", choices = [0, 3]}, true), 1.5]]
	var house := [PackedVector2Array([Vector2(0.25, 0.75), Vector2(0.25, 0.45), Vector2(0.5, 0.22), Vector2(0.75, 0.45),
			Vector2(0.75, 0.75), Vector2(0.25, 0.75)]), PackedVector2Array([Vector2(0.45, 0.75), Vector2(0.45, 0.58),
			Vector2(0.56, 0.58), Vector2(0.56, 0.75)]), PackedVector2Array([Vector2(0.85, 0.15)])]
	var v := {phase = "vyber", left = 8.0, twist = "", painter = 0, guesses = [], strokes = []}
	return [[v, 1.5], [v.merged({phase = "kresleni", left = 40.0, strokes = house.slice(0, 2),
			guesses = ["krabice", "psí bouda", "šipka nahoru"]}, true), 0.8],
		[v.merged({phase = "kresleni", left = 30.0, twist = "otocene", strokes = house, guesses = ["raketa"]}, true), 0.8],
		[v.merged({phase = "odhaleni", twist = "otocene", success = true, word = "dům", strokes = house, guesses = ["raketa", "dům"]}, true), 0.7]]
