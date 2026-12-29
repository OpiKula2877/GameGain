extends SceneTree
## Vyfotí opravdovou rozehranou hru pro obchod. Herna běží jako vždycky, za oba hráče hrají boti
## a partie začíná uprostřed, s vymyšlenými prachy, Palicemi a místy na mapě.
## python testy/skryte.py --path . -s testy/screenshoty.gd -- --snimky=slozka --port=48800
##   --mapa=sidliste [--sekund=30]   partie na mapě
##   --jen=tanky,rizky               vybrané minihry
##   --obsazeni=pepa,bob

const EVERY := 0.9

var _args := OS.get_cmdline_user_args()
var _herna: Herna
var _other: BotPlayer
var _dir := ""


func _initialize() -> void:
	var port := Main.option(_args, "port", "48800").to_int()
	Net.game_port = port
	Discovery.default_port = port + 1
	SaveFile.default_path = "user://foto_%d.json" % port
	PairMemory.default_path = "user://foto_%d_dvojice.sav" % port
	_dir = Main.option(_args, "snimky", "build/screenshoty")
	DirAccess.make_dir_recursive_absolute(_dir)
	_go.call_deferred()


func _go() -> void:
	var main: Node = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 60:
		root.size = Vector2i(1600, 900)
		await process_frame
	_herna = main.get_child(1)
	_other = BotPlayer.new(0, 0.85, 11)
	var only := Main.option(_args, "jen", "").split(",", false)
	if only.is_empty():
		await _map()
	for id in only:
		await _minigame(id)
	quit()


func _start(map: String) -> void:
	var state := GameState.create({map = map, bot = "tezky", length = 45}, 12)
	var cast := Main.option(_args, "obsazeni", "pepa,bob").split(",")
	state.round = 7
	state.used_minigames.assign(["sumo", "deka"])
	for p in 2:
		var one := state.players[p]
		one.pawn = cast[p]
		one.name = Data.pawn(cast[p]).name
		one.pos = [21, 24][p]
		one.money = [17, 12][p]
		one.clubs = [2, 1][p]
		one.puffs = [6, 9][p]
		one.wins = [4, 3][p]
	state.tokens = ["foto", Seats.BOT]
	_herna.net.seats._tokens = ["foto", Seats.BOT] as Array[String]
	_herna.net.seats._peers = [-2, Seats.BOT_PEER] as Array[int]
	_herna._begin(state)


func _map() -> void:
	var map := Main.option(_args, "mapa", "sidliste")
	_start(map)
	await _film("mapa_" + map, func() -> bool: return true, Main.option(_args, "sekund", "30").to_float())


func _minigame(id: String) -> void:
	_start(Main.option(_args, "mapa", "sidliste"))
	_herna.flow.stake = "vsechno"
	_herna.flow._open_minigame(id)
	_herna._sync()
	var game := _herna.flow.minigame
	await _film(id, func() -> bool: return _herna.flow.minigame == game, 80.0)


## Hraje a fotí, dokud platí podmínka.
func _film(name: String, going: Callable, longest: float) -> void:
	var time := 0.0
	var next := 0.0
	var i := 0
	while going.call() and time < longest:
		await process_frame
		var delta := root.get_process_delta_time()
		time += delta
		if not _herna._events.busy:
			for action in _other.think(_herna.flow, delta):
				_herna._on_action(0, action)
		next -= delta
		if next <= 0.0 and (_herna.flow.phase == "minihra" or name.begins_with("mapa")):
			next = EVERY
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [_dir, name, i], 0.95)
			i += 1
	print("%s: %d snímků" % [name, i])
