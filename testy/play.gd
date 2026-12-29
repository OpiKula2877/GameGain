extends SceneTree
## Spustí skutečnou hru pro zkoušky. Argumenty navíc:
##   --bot            mačká náhodná povolená tlačítka
##   --snimky=slozka  každé 2 s uloží snímek okna
##   --rychlost=4     zrychlí animace
##   --sam            na PC zvolí hru proti botovi, stačí tedy jeden telefon
##   --pokracovat     robot zvolí rozehranou hru
##   --konec=sekundy  ukončí program
##   --port=47900     vlastní port, ať se zkoušky neperou mezi sebou ani se skutečnou hrou
##   --jen=sumo,deka  po připojení obou telefonů odehraje jen tyhle minihry a skončí
##   --do-konce       odehraje celou partii, Herna vypisuje kola a po statistikách všichni skončí
##   --mapa=valhala  robot vybere tuhle mapu, jinak náhodnou
##   --obsazeni=zdenda,kapr  figurky pro --jen

const BOT_BUTTON := "Hrát proti botovi"
const NOT_FOR_BOTS := [BOT_BUTTON, "II", "Konec", "Odveta", "Pokračovat v rozehrané", "Připojit na adresu"]
## Déle nesmí trvat žádná minihra.
const LONGEST := 90.0

var _args := OS.get_cmdline_user_args()
var _rng := RandomNumberGenerator.new()
var _phone: Ovladac
## Poslední pohled, který telefon dostal.
var _view := {}


func _initialize() -> void:
	Engine.time_scale = Main.option(_args, "rychlost", "1").to_float()
	var port := Main.option(_args, "port", "")
	if port != "":
		_isolate(port.to_int())
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	_rng.seed = hash(str(_args))
	await process_frame
	var role: Node = main.get_child(1)
	var only := Main.option(_args, "jen", "").split(",", false)
	if role is Ovladac:
		_phone = role
		_phone.net.view_received.connect(func(view: Dictionary) -> void: _view = view)
		if not only.is_empty():
			_quit_with_host()
	elif not only.is_empty():
		_only(role, only)
	if _args.has("--do-konce"):
		_to_the_end(role)
	if _args.has("--bot"):
		_bot()
	var dir := Main.option(_args, "snimky", "")
	if dir != "":
		_shots(dir)
	var end := Main.option(_args, "konec", "")
	if end != "":
		create_timer(end.to_float()).timeout.connect(quit)


## Vlastní port odděluje zkoušky, které běží naráz, od sebe i od skutečné hry. S ní i uloženou hru.
func _isolate(port: int) -> void:
	Net.game_port = port
	Discovery.default_port = port + 1
	SaveFile.default_path = "user://zkouska_%d.json" % port
	PairMemory.default_path = "user://zkouska_%d_dvojice.sav" % port


# --- Robot ---

func _bot() -> void:
	var next_press := 0.0
	while true:
		await create_timer(0.05).timeout
		if _phone and _play_sample():
			continue
		next_press -= 0.05
		if next_press <= 0.0:
			next_press = 0.25
			_press_something()


func _press_something() -> void:
	for s: SettingsScreen in root.find_children("*", "SettingsScreen", true, false):
		var map := Main.option(_args, "mapa", "")
		if s.maps.has(map):
			s.maps[map].button_pressed = true
	var buttons: Array = root.find_children("*", "Button", true, false).filter(func(b: Button) -> bool:
		return b.is_visible_in_tree() and not b.disabled and b.text not in NOT_FOR_BOTS)
	if _args.has("--pokracovat"):
		for b: Button in root.find_children("*", "Button", true, false):
			if b.text == "Pokračovat v rozehrané" and b.is_visible_in_tree():
				print("pokračuji v rozehrané")
				buttons = [b]
	if _args.has("--sam"):
		for b: Button in root.find_children("*", "Button", true, false):
			if b.text == BOT_BUTTON and b.is_visible_in_tree():
				print("hraje se proti botovi")
				buttons = [b]
	if not buttons.is_empty():
		buttons[_rng.randi() % buttons.size()].pressed.emit()


## V minihře hraje robot podle vzorku testy/hry/<id>.gd. Vrátí, jestli právě běží minihra.
func _play_sample() -> bool:
	if _view.get("screen", "") != "minihra" or _phone._screen_name != "minihra":
		return false
	var sample := GameSample.of(_view.id)
	if sample == null:
		_scribble()
		return true
	var data := sample.input(_rng, _view.game)
	if not data.is_empty():
		_phone._screen._game.input.emit(data)
	return true


# --- Jen vybrané minihry ---

## Počká na oba telefony, odehraje vybrané minihry za sebou, vypíše výsledky a skončí.
func _only(herna: Herna, ids: PackedStringArray) -> void:
	while not herna.net.seats.all_connected():
		await process_frame
	var cast := Main.option(_args, "obsazeni", "pepa,bob").split(",")
	for id in ids:
		var state := GameState.create({}, _rng.randi())
		state.round = 1
		for p in 2:
			state.players[p].pawn = cast[p]
		herna._begin(state)
		herna.flow.stake = "vsechno"
		if MinigameRegistry.create(id).info().kind == "solo":
			state.current = _rng.randi() % 2
			herna.flow._activities = [id]
			herna.flow._land_on_activity()
		else:
			herna.flow._open_minigame(id)
		herna._sync()
		var game := herna.flow.minigame
		var played := 0.0
		while herna.flow.minigame == game and played < LONGEST:
			await process_frame
			if herna.flow.phase == "minihra":
				played += root.get_process_delta_time()
		if herna.flow.minigame == game:
			push_error("%s neskončila ani za %d s" % [id, LONGEST])
			quit(1)
			return
		print("%s: %s za %.0f s" % [id, game.result(), played])
		# Další hra až po obrazovce s výsledkem, jinak by jí scénu zavřela.
		await create_timer(1.0).timeout
		while herna._events.busy:
			await process_frame
	quit()


## Telefon skončí s Hernou. Dokud se nepřipojí, zkouší to dál, Herna může startovat později.
func _quit_with_host() -> void:
	await _phone.net.connected
	_phone.net.disconnected.connect(quit)


# --- Celá partie ---

func _to_the_end(role: Node) -> void:
	if role is Ovladac:
		_quit_with_host()
		return
	var last := -1
	while true:
		await create_timer(0.2).timeout
		var flow: GameFlow = role.flow
		if flow == null:
			continue
		if flow.state.round != last:
			last = flow.state.round
			print("kolo %d, %d s" % [last, Time.get_ticks_msec() / 1000])
		if flow.phase == "statistiky":
			print("KONEC PARTIE")
			await create_timer(4.0).timeout
			quit()
			return


func _shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var i := 0
	while true:
		await create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%03d.png" % [dir,
				Main.option(_args, "profil", "pc"), i])
		i += 1


## Klepnutí a krátký tah na náhodném místě, tedy střelba i kreslení.
func _scribble() -> void:
	var at := Vector2(_rng.randf_range(40, 360), _rng.randf_range(150, 500))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = at
	root.push_input(press)
	for i in 6:
		var move := InputEventMouseMotion.new()
		move.position = at + Vector2(i * 9, sin(i) * 25)
		root.push_input(move)
	var release := press.duplicate()
	release.pressed = false
	release.position = at + Vector2(54, 0)
	root.push_input(release)
