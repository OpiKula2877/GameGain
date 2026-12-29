extends SceneTree
## Vyfotí mapu, figurky a kostky bez hraní.
## godot --path . -s testy/ukazka.gd -- --snimky=slozka [--mapa=sidliste|kopec|valhala] [--delka=45] [--jen=celek,stanek]
## S --nahled-mapy uloží obrázky map (nebo jen --mapa) do ui/obrazky pro výběr v nastavení.

const HILL_SHOTS := {
	"celek": [Vector3(19, 11.5, 9), Vector3(0, 3.0, 0)],
	"cesta": [Vector3(13.0, 4.2, 5.0), Vector3(8.0, 1.2, -1.0)],
	"stanek": [], "aktivita": [], "vrchol": [Vector3(3.8, 10.6, 3.2), Vector3(0, 8.4, 0)],
	"vesnice": [Vector3(4, 9.5, 3), Vector3(17, 1.0, 9)],
	"figurka": [],
}
## Záběry jako [oko, cíl]. Číslo je podíl cesty, na který se dívá kamera ze hry.
const ESTATE_SHOTS := {
	"celek": [Estate.OVERVIEW_EYE, Estate.OVERVIEW_AIM],
	"celek_zleva": [Vector3(-4.4, 14.0, 25.6), Estate.OVERVIEW_AIM],
	"zastavka": [Vector3(-6.0, 3.2, 17.0), Vector3(-9.0, 0.9, 9.5)],
	"parkoviste": [Vector3(3.0, 3.4, 17.2), Vector3(4.0, 0.6, 9.0)],
	"dvur": [Vector3(0.5, 5.2, 13.2), Vector3(0.0, 1.0, 4.0)],
	"pasaz": [Vector3(-3.0, 4.4, 7.2), Vector3(-2.4, 2.6, -3.0)],
	"leseni": [Vector3(-1.5, 7.2, 6.4), Vector3(-1.0, 5.2, -5.0)],
	"vez": [Vector3(9.5, 6.0, 6.5), Vector3(5.5, 4.8, -4.0)],
	"strecha": [Vector3(1.4, 11.2, -2.2), Vector3(-1.4, 9.5, -10.5)],
	"stanek": [], "aktivita": [], "figurka": [],
	"hra_start": 0.0, "hra_dvur": 0.32, "hra_pasaz": 0.5, "hra_leseni": 0.71, "hra_veze": 0.79,
	"hra_patro2": 0.86, "hra_strecha": 1.0,
}
const VALHALLA_SHOTS := {
	"celek": [Valhalla.OVERVIEW_EYE, Valhalla.OVERVIEW_AIM],
	"molo": [Vector3(-10.5, 3.6, 16.5), Vector3(-9.0, 0.6, 5.5)],
	"zatacka": [Vector3(8.5, 6.4, 13.5), Vector3(9.5, 2.2, 3.0)],
	"stena": [Vector3(-1.0, 6.4, 13.0), Vector3(-0.5, 3.4, 1.0)],
	"socha": [Vector3(-11.6, 6.4, 7.4), Vector3(-12.6, 5.0, 0.0)],
	"schody_k_brane": [Vector3(3.6, 14.4, 1.0), Vector3(0.0, 12.6, -13.0)],
	"stanek": [], "aktivita": [], "figurka": [],
	"hra_start": 0.0, "hra_rameno": 0.12, "hra_zatacka": 0.25, "hra_stred": 0.5, "hra_vys": 0.72, "hra_podesta": 0.9,
	"hra_brana": 1.0, "hra_otevreno": 1.0, "celek_otevreno": [Valhalla.OVERVIEW_EYE, Valhalla.OVERVIEW_AIM],
}
const SHOTS := {"kopec": HILL_SHOTS, "sidliste": ESTATE_SHOTS, "valhala": VALHALLA_SHOTS}

var _cam: Camera3D


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--nahled-mapy"):
		await _previews()
		quit()
		return
	var dir := Main.option(args, "snimky", "build/ukazka")
	DirAccess.make_dir_recursive_absolute(dir)
	root.size = Vector2i(1600, 900)
	var id := Main.option(args, "mapa", "sidliste")
	var only := Main.option(args, "jen", "")
	var board := _board(int(Main.option(args, "delka", "45")))
	var map := await _stage(id, board, [4, 5] if id == "kopec" else [2, 3])
	var shots: Dictionary = SHOTS[id]
	for name: String in shots:
		if only != "" and not only.split(",").has(name):
			continue
		await _shoot(map, board, name, shots[name])
		await _photo(dir, name)
		if name in ["celek", "hra_leseni", "hra_strecha", "hra_stred", "hra_otevreno"]:
			await _measure(name)
	if only != "":
		quit()
		return
	map.queue_free()
	await _figures(dir)
	quit()


func _stage(id: String, board: Board, at: Array) -> BoardMap:
	var started := Time.get_ticks_msec()
	var map := BoardMap.create(id, board)
	root.add_child(map)
	map.set_pawns(["pepa", "bob"] as Array[String], Array(at, TYPE_INT, "", null) as Array[int])
	print("stavba %d ms" % (Time.get_ticks_msec() - started))
	await process_frame
	await process_frame
	map.set_process(false)
	_cam = Camera3D.new()
	_cam.fov = 50
	map.add_child(_cam)
	_cam.make_current()
	return map


func _shoot(map: BoardMap, board: Board, name: String, shot: Variant) -> void:
	var front := not map is Hill
	var points := map._points
	if shot is float:
		var field := roundi(board.top() * shot)
		_place(map, field, mini(field + 1, board.top()))
		if map is Valhalla and name != "hra_brana" and field == board.top():
			await (map as Valhalla).open_gates()
		shot = map.follow_view(map.pawn(0).position)
	elif name == "stanek":
		var p := points[board.stands[0]]
		var out := map._outward(p)
		shot = [p + out * 2.6 + Vector3(0, 1.6, 0), p - out + Vector3(0, 0.75, 0)]
	elif name == "aktivita":
		var p := points[board.fields.find("aktivita", 6)]
		shot = [p + map._outward(p) * 5.4 + Vector3(0.4, 2.6, 0), p + Vector3(0, 0.75, 0)]
	elif name == "figurka":
		var p := points[4]
		if front:
			_place(map, 4, 4)
		shot = [p + (Vector3(1.0, 1.35, 2.9) if front else Vector3(2.6, 1.3, 1.6)), p + Vector3(0, 0.6, 0.0 if front else 0.4)]
	for tip in map.find_children("*", "MeshInstance3D", true, false):
		if tip.get_parent() is Pawn and tip.has_meta("glow"):
			tip.visible = name.begins_with("celek")
	_cam.look_at_from_position(shot[0], shot[1])


func _place(map: BoardMap, a: int, b: int) -> void:
	map._pos = [a, b]
	map._settle()


func _measure(name: String) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var frames := Engine.get_frames_drawn()
	var from := Time.get_ticks_usec()
	await create_timer(2.0).timeout
	print("%s: %d snímků za sekundu, %d vykreslení" % [name, (Engine.get_frames_drawn() - frames) * 1000000.0 / (Time.get_ticks_usec() - from),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])


func _figures(dir: String) -> void:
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


## Obrázky map pro nastavení, 640×360.
func _previews() -> void:
	DirAccess.make_dir_recursive_absolute("res://ui/obrazky")
	root.size = Vector2i(1280, 720)
	var only := Main.option(OS.get_cmdline_user_args(), "mapa", "")
	for id: String in SHOTS:
		if only != "" and id != only:
			continue
		var board := _board(45)
		var map := await _stage(id, board, [9, 10] if id == "kopec" else [15, 17])
		var shot: Array = [Vector3(17, 9.8, 9.5), Vector3(0, 3.6, 0)] if id == "kopec" else SHOTS[id].celek
		_cam.look_at_from_position(shot[0], shot[1])
		_cam.fov = 44
		for i in 40:
			await process_frame
		await RenderingServer.frame_post_draw
		var image := root.get_texture().get_image()
		image.resize(640, 360, Image.INTERPOLATE_LANCZOS)
		image.save_webp("res://ui/obrazky/mapa_%s.webp" % id, true, 0.84)
		print("mapa_%s" % id)
		map.queue_free()
		await process_frame


func _photo(dir: String, name: String) -> void:
	for i in 25:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [dir, name], 0.92)
	print(name)


func _board(length: int) -> Board:
	var random := RandomNumberGenerator.new()
	random.seed = 3
	var board := Board.generate(length, random)
	# Zhruba každé sedmé políčko, stejný podíl má i hra.
	for i in range(5, length, 7):
		board.fields[i] = "aktivita"
	return board
