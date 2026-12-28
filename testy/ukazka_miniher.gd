extends SceneTree
## Vyfotí scény a telefony miniher v typických chvílích ze vzorků testy/hry/<id>.gd, bez sítě.
## godot --path . -s testy/ukazka_miniher.gd -- --snimky=slozka [--jen=serif,sumo] [--obsazeni=zdenda,kapr] [--co=pc|telefon] [--od=5]
## --od postaví scénu až v dané chvíli, takže je vidět, jak vypadá po výpadku uprostřed hry.
## Vznikne <id>_<chvíle>.jpg (PC), <id>_telefon_<chvíle>.jpg (oba telefony na nejmenším displeji)
## a <id>_telefon_vysoky.jpg (první herní chvíle na dlouhém displeji).

const SMALL := Vector2(405, 720)
const TALL := Vector2(412, 915)

var _dir := ""
var _from := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = Main.option(args, "snimky", "build/ukazka")
	_from = int(Main.option(args, "od", "0"))
	DirAccess.make_dir_recursive_absolute(_dir)
	# Velikost okna platí až po prvním snímku.
	await process_frame
	root.size = Vector2i(1600, 900)
	# Bez svislé synchronizace, aby bylo vidět, kolik snímků scéna opravdu zvládne.
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	for i in 5:
		await process_frame
	var only := Main.option(args, "jen", "").split(",", false)
	var what := Main.option(args, "co", "")
	var cast: Array[String] = []
	cast.assign(Main.option(args, "obsazeni", "pepa,bob").split(","))
	for id in MinigameRegistry.ids():
		if not only.is_empty() and not only.has(id):
			continue
		if what != "telefon":
			await _scene(id, cast)
		if what != "pc":
			await _phones(id)
	quit()


func _scene(id: String, cast: Array[String]) -> void:
	var started := Time.get_ticks_msec()
	var scene: SceneScreen = MinigameRegistry.pc_screen(id)
	scene.set_cast(cast, ["Hráč Jedna", "Hráč Dva"] as Array[String])
	root.add_child(scene)
	print("%s: stavba %d ms" % [id, Time.get_ticks_msec() - started])
	var i := _from
	var rates: Array[int] = []
	for m: Dictionary in GameSample.of(id).moments().slice(_from):
		var end := Time.get_ticks_msec() + int(m.wait * 1000)
		var from := Time.get_ticks_msec()
		var frames := 0
		# Pohled chodí každý snímek stejně jako ve hře.
		while Time.get_ticks_msec() < end or frames < 3:
			scene.show_view(m.pc)
			await process_frame
			frames += 1
		if i > _from:
			rates.append(frames * 1000 / maxi(1, Time.get_ticks_msec() - from))
		await _shot("%s_%d" % [id, i])
		i += 1
	print("%s: snímků za sekundu nejméně %d, nejvíc %d" % [id, rates.min(), rates.max()])
	scene.queue_free()
	await process_frame


func _phones(id: String) -> void:
	var landscape: bool = MinigameRegistry.create(id).info().get("landscape", false)
	# Telefony se kreslí bod na bod, ať je vidět skutečná velikost písma.
	var mode := root.content_scale_mode
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	var i := 0
	var moments := GameSample.of(id).moments()
	for m: Dictionary in moments:
		await _pair(id, m, landscape, SMALL, "%s_telefon_%d" % [id, i])
		i += 1
	await _pair(id, moments[1], landscape, TALL, "%s_telefon_vysoky" % id)
	root.content_scale_mode = mode


## Oba telefony vedle sebe, na šířku pod sebou. Tlačítko pauzy je tu jen naznačené.
func _pair(id: String, m: Dictionary, landscape: bool, display: Vector2, file: String) -> void:
	if landscape:
		display = Vector2(display.y, display.x)
	var both: BoxContainer = Ui.column(16) if landscape else Ui.row(16)
	root.add_child(both)
	for p in 2:
		var frame := Control.new()
		frame.custom_minimum_size = display
		frame.clip_contents = true
		both.add_child(frame)
		var back := ColorRect.new()
		back.color = Ui.NIGHT
		frame.add_child(Ui.fill(back))
		var screen: PhoneScreen = load("res://ovladac/screens/minigame.gd").new()
		frame.add_child(Ui.fill(screen))
		screen.show_view({id = id, player = p, landscape = landscape, game = m.phones[p]})
		var pause := Panel.new()
		pause.add_theme_stylebox_override("panel", Ui.box(Color(Ui.MUTED, 0.35), 12, 0))
		pause.size = Vector2(48, 44)
		pause.position = Vector2((display.x - 48) / 2.0 if landscape else display.x - 60, 12)
		frame.add_child(pause)
	await create_timer(0.35).timeout
	var area := display * (Vector2(1, 2) if landscape else Vector2(2, 1)) + (Vector2(0, 16) if landscape else Vector2(16, 0))
	await _shot(file, Rect2i(Vector2i.ZERO, Vector2i(area)))
	both.queue_free()
	await process_frame


func _shot(file: String, area := Rect2i()) -> void:
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	if area.has_area():
		image = image.get_region(area.intersection(Rect2i(Vector2i.ZERO, image.get_size())))
	image.save_jpg("%s/%s.jpg" % [_dir, file], 0.92)
