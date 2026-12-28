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
		for m: Dictionary in GameSample.of(id).moments():
			scene.show_view(m.pc)
			await create_timer(m.wait).timeout
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%d.jpg" % [dir, id, i], 0.92)
			i += 1
		print("%s: snímků za sekundu %d" % [id, Engine.get_frames_per_second()])
		scene.queue_free()
		await process_frame
		await _phones(id, dir)
	quit()


## Oba telefony vedle sebe ve všech chvílích.
func _phones(id: String, dir: String) -> void:
	var i := 0
	for m: Dictionary in GameSample.of(id).moments():
		var row := Ui.row(20)
		root.add_child(row)
		for p in 2:
			var frame := Ui.panel(Control.new(), Ui.NIGHT, 0)
			frame.custom_minimum_size = Vector2(405, 720)
			frame.clip_contents = true
			row.add_child(frame)
			var screen: PhoneScreen = load("res://ovladac/screens/minigame.gd").new()
			frame.add_child(screen)
			screen.show_view({id = id, player = p, game = m.phones[p]})
		await create_timer(0.35).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().get_region(Rect2i(0, 0, 830, 720)).save_jpg(
				"%s/%s_telefon_%d.jpg" % [dir, id, i], 0.92)
		row.queue_free()
		await process_frame
		i += 1
