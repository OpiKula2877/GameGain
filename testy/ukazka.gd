extends SceneTree
## Vyfotí kopec, figurky a kostky bez hraní.
## godot --path . -s testy/ukazka.gd -- --snimky=slozka

const SHOTS := {
	"celek": [Vector3(19, 11.5, 9), Vector3(0, 3.0, 0)],
	"cesta": [Vector3(13.0, 4.2, 5.0), Vector3(8.0, 1.2, -1.0)],
	"stanek": [], "vrchol": [Vector3(3.8, 10.6, 3.2), Vector3(0, 8.4, 0)],
	"vesnice": [Vector3(4, 9.5, 3), Vector3(17, 1.0, 9)],
	"figurka": [],
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var dir := Main.option(OS.get_cmdline_user_args(), "snimky", "build/ukazka")
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1600, 900)
	var started := Time.get_ticks_msec()
	var board := _board()
	var hill := Hill.new(board)
	root.add_child(hill)
	var ids: Array[String] = ["pepa", "bob"]
	var at: Array[int] = [4, 5]
	hill.set_pawns(ids, at)
	print("stavba %d ms" % (Time.get_ticks_msec() - started))
	hill.set_process(false)
	await process_frame
	await process_frame
	var points := HillGeometry.points(board.top())
	var cam := Camera3D.new()
	cam.fov = 50
	hill.add_child(cam)
	cam.make_current()
	for name: String in SHOTS:
		var shot: Array = SHOTS[name]
		if name == "stanek":
			var p := points[board.stands[0]]
			var out := Vector3(p.x, 0, p.z).normalized()
			shot = [p + out * 2.2 + Vector3(0, 1.5, 0), p - out + Vector3(0, 0.75, 0)]
		elif name == "figurka":
			var p := points[4]
			shot = [p + Vector3(2.6, 1.3, 1.6), p + Vector3(0, 0.6, 0.4)]
		cam.look_at_from_position(shot[0], shot[1])
		await _photo(dir, name)
	await create_timer(1.0).timeout
	print("snímků za sekundu %d" % Engine.get_frames_per_second())
	hill.queue_free()
	var back := ColorRect.new()
	back.color = Ui.PLUM
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(back)
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	root.add_child(row)
	for id in ["bob", "babka", "kapr", "pepa", "zdenda", "lubos"]:
		row.add_child(PawnView.new(id, 330))
	await _photo(dir, "figurky")
	row.queue_free()
	for value in [2, 5]:
		var stage := DiceStage.new()
		root.add_child(stage)
		stage.throw(TetraDie.new() if value == 2 else CubeDie.new(), value, str(value), 3.0)
		await create_timer(2.3).timeout
		await _photo(dir, "kostka%d" % value)
		stage.queue_free()
	quit()


func _photo(dir: String, name: String) -> void:
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, name], 0.92)
	print(name)


func _board() -> Board:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	return Board.generate(45, random)
