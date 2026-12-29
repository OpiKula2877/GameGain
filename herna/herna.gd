class_name Herna
extends Node
## PC: drží hru, přijímá akce telefonů, přehrává události a kreslí společnou obrazovku.

const VIEW_INTERVAL := 0.066

var net: Net
var flow: GameFlow

var _discovery: Discovery
var _layer: CanvasLayer
var _connect: ConnectScreen
var _hill: BoardMap
var _hud: Hud
var _dice: DiceStage
var _screen: Control
var _pause: PcScreen
var _pause_text: Label
var _events: EventPlayer
var _bongo := Moderator.new()
## Hráč, za kterého hraje počítač, jinak null.
var _bot: BotPlayer
var _next_views := 0.0
var _settings_for_bot := false


func _ready() -> void:
	_layer = CanvasLayer.new()
	add_child(_layer)
	_events = EventPlayer.new()
	_events.handlers = _handlers()
	_events.finished.connect(_sync)
	add_child(_events)
	_pause = PcScreen.new(800.0, 0.94)
	var sign := Ui.sign("PAUZA", 170, Ui.GOLD)
	sign.dead = [3]
	_pause.column.add_child(sign)
	_pause_text = Ui.label("", 30)
	_pause.column.add_child(_pause_text)
	_pause.visible = false
	var top_layer := CanvasLayer.new()
	top_layer.layer = 5
	top_layer.add_child(_pause)
	add_child(top_layer)
	# Mapa na ukázku, ať je na co koukat, než se všichni připojí.
	_hill = BoardMap.create(GameState.DEFAULTS.map, Board.generate(45, RandomNumberGenerator.new()))
	add_child(_hill)
	_show_connect()
	net.player_joined.connect(_on_joined)
	net.player_left.connect(_on_left)
	net.action_received.connect(_on_action)
	if net.host() != OK:
		_connect.set_error("Port %d je obsazený. Neběží už jedna Huliva?" % Net.game_port)
		return
	_discovery = Discovery.new()
	add_child(_discovery)
	_discovery.start_host(Net.game_port)


func _process(delta: float) -> void:
	if flow == null or _events.busy:
		return
	var events := flow.tick(delta)
	if not events.is_empty():
		_play(events)
	elif flow.phase == "minihra" and not flow.is_halted():
		_screen.show_view(flow.minigame.view_for(Minigame.PC))
		_next_views -= delta
		if _next_views <= 0.0:
			_send_views()
	if _bot and not _events.busy:
		for action in _bot.think(flow, delta):
			_on_action(net.seats.bot_seat(), action)


# --- Spojení ---

func _on_joined(player: int) -> void:
	print("připojen ", player)
	_seats_changed(player, true)


func _on_left(player: int) -> void:
	print("odpojen ", player)
	_seats_changed(player, false)


func _seats_changed(player: int, connected: bool) -> void:
	if flow:
		flow.set_connected(player, connected)
		_update_pause()
	else:
		net.seats.forget_disconnected()
		# Místo bota si vzal druhý telefon, nastavení se nabídne znovu bez něj.
		if _settings_for_bot and net.seats.bot_seat() < 0 and net.seats.all_connected():
			_show_settings()
		if _connect:
			_connect.set_seats([net.seats.peer_of(0) != 0, net.seats.peer_of(1) != 0])
			if net.seats.all_connected():
				_show_settings()
		elif not net.seats.all_connected():
			_show_connect()
	_send_views()


func _on_action(player: int, action: Dictionary) -> void:
	if flow == null:
		return
	if _events.busy and str(action.get("a")) != "pauza":
		return
	var events := flow.act(player, action)
	if events.is_empty():
		return
	var kind: String = events[0].e
	if kind == "vstup" and events.size() == 1 and _is_live(action):
		return
	if kind == "pauza" or (kind == "vstup" and events.size() == 1):
		_update_pause()
		_send_views()
	elif kind == "odveta":
		_new_game(flow.state.settings, [flow.state.players[0].pawn, flow.state.players[1].pawn])
	elif kind == "konec":
		get_tree().quit()
	else:
		_play(events)


## Průběžný vstup, třeba joystick, chodí až 20× za sekundu od každého. Pohled po něm neodchází hned,
## počká na pravidelné odeslání. Telefon takový vstup označí {live = true} přímo v datech minihry.
static func _is_live(action: Dictionary) -> bool:
	var live: Variant = action.data.get("live")
	return live is bool and live


func _send_views() -> void:
	_next_views = VIEW_INTERVAL
	for p in 2:
		net.send_view(p, _view_for(p))


func _view_for(p: int) -> Dictionary:
	if flow == null:
		return {screen = "lobby", step = 0, player = p, can_pause = false,
				text = "Nastav hru myší na PC." if net.seats.bot_seat() >= 0 else "Nastavte hru myší na PC." if net.seats.all_connected() else "Čekáme na druhého. Hrát se dá i proti botovi, klikni na PC."}
	if _events.busy and not flow.is_halted():
		return {screen = "cekej", step = flow.step, player = p, can_pause = true,
				title = "Koukej na PC", text = ""}
	var view := flow.view_for(p)
	if view.screen == "statistiky":
		view.king = MapKing.title(_map())
	return view


# --- Obrazovky ---

func _show(screen: Control) -> void:
	if _screen:
		_screen.queue_free()
	_screen = screen
	_connect = screen as ConnectScreen
	if screen:
		_layer.add_child(screen)
		if not screen is SceneScreen:
			Ui.flicker_in(screen)


func _show_connect() -> void:
	var s := ConnectScreen.new()
	s.set_addresses(Addresses.usable(IP.get_local_addresses()))
	s.set_seats([net.seats.peer_of(0) != 0, net.seats.peer_of(1) != 0])
	s.bot_wanted.connect(_seat_bot)
	_show(s)


func _seat_bot() -> void:
	net.seats.seat_bot()
	_seats_changed(net.seats.bot_seat(), true)


func _show_settings() -> void:
	var saved := SaveFile.read()
	_settings_for_bot = net.seats.bot_seat() >= 0
	var s := SettingsScreen.new(saved != null, SettingsScreen.MAPS, _settings_for_bot)
	s.start.connect(func(settings): _new_game(settings, []))
	s.resume.connect(func(): _begin(saved))
	_show(s)


func _new_game(settings: Dictionary, pawns: Array) -> void:
	SaveFile.clear()
	var state := GameState.create(settings, randi())
	state.tokens = net.seats.tokens()
	PairMemory.recall(state)
	_begin(state)
	if pawns.size() == 2:
		for p in 2:
			flow.act(p, {a = "figurka", id = pawns[p], step = flow.step})
		# Když u odvety jeden telefon chybí, hra stojí a postavy si hráči vyberou po jeho návratu.
		if not flow.is_halted():
			_place_pawns()
		_sync()


func _begin(state: GameState) -> void:
	net.seats.arrange(state.tokens)
	state.tokens = net.seats.tokens()
	var bot := net.seats.bot_seat()
	net.seats.bot_yields = false
	_bot = BotPlayer.new(bot, BotPlayer.skill_of(state.settings.get("bot", "")), randi()) if bot >= 0 else null
	flow = GameFlow.new(state, MinigameRegistry.create, MinigameRegistry.pool(state.settings.get("map", ""), _bot != null),
			MinigameRegistry.activities(state.settings.get("map", "")))
	for p in 2:
		flow.set_connected(p, net.seats.peer_of(p) != 0)
	if _hill:
		_hill.queue_free()
	if _hud:
		_hud.queue_free()
		_dice.queue_free()
	_show(null)
	net.expect_freeze()
	_hill = BoardMap.create(state.settings.map, state.board)
	add_child(_hill)
	net.freeze_over()
	_dice = DiceStage.new()
	_layer.add_child(_dice)
	_hud = Hud.new()
	_layer.add_child(_hud)
	if state.players[1].pawn != "" and state.players[0].pawn != "":
		_place_pawns()
	_hud.say(_bongo.line("start", "", "", _map()))
	_sync()


func _refresh_hud() -> void:
	_hud.refresh(flow.state, flow.finale.before if flow.phase == "finale" else [])


func _place_pawns() -> void:
	var s := flow.state
	_hill.set_pawns([s.players[0].pawn, s.players[1].pawn] as Array[String],
			[s.players[0].pos, s.players[1].pos] as Array[int])


## Po animacích srovná obrazovku PC i telefonů se stavem hry.
func _sync() -> void:
	_refresh_hud()
	_hud.visible = flow.phase not in ["figurky", "minihra"]
	_hud.show_title("")
	match flow.phase:
		"figurky":
			if not _screen is PawnsScreen:
				_show(PawnsScreen.new())
			_screen.refresh(flow.state)
		"poradi":
			_show(null)
			_hill.follow(-1)
			_hud.show_title("Kdo začne? Házejte oba.")
		"hod":
			_show(null)
			SaveFile.write(flow.state)
			PairMemory.write(flow.state)
			_hill.follow(flow.state.current)
			_hud.show_title("Hraje %s" % _name(flow.state.current), Ui.PLAYER[flow.state.current])
		"stanek":
			_hud.show_title(flow.stand_text(), Ui.PLAYER[flow.state.current])
		"huliva":
			_show(null)
			var who := flow.huliva_player()
			_hill.follow(who)
			_hud.show_title(flow.huliva_text() if flow.huliva_rolled() else "%s hází Hulivou" % _name(who),
					Ui.PLAYER[who])
		"pravidla":
			if not _screen is RulesScreen:
				_show(RulesScreen.new(flow.minigame.info(), flow.stake, flow.state.players, _new_scene()))
			_screen.set_waiting(flow.waiting_names())
		"minihra":
			if not SceneScreen.belongs(_screen, flow.minigame):
				# Scéna už většinou stojí pod pravidly.
				var scene: SceneScreen = _screen.release_scene() if _screen is RulesScreen else null
				_show(scene if scene else _new_scene())
			_screen.show_view(flow.minigame.view_for(Minigame.PC))
		"finale":
			if not _screen is FinaleScreen:
				_show(FinaleScreen.new(flow.state.players, MapKing.title(_map())))
		"statistiky":
			SaveFile.clear()
			PairMemory.write(flow.state)
			_hill.follow(-1)
			_hud.visible = false
			_show(StatsScreen.new(flow.state, flow.finale.winner))
	_update_pause()
	_send_views()


## 3D scéna právě vylosované minihry.
func _new_scene() -> SceneScreen:
	# Scéna se postaví ještě v tomhle snímku, na slabém PC to chvíli trvá.
	net.expect_freeze()
	net.freeze_over()
	var scene: SceneScreen = MinigameRegistry.pc_screen(flow.minigame.info().id)
	scene.game = flow.minigame
	scene.set_cast([flow.state.players[0].pawn, flow.state.players[1].pawn] as Array[String], _names())
	return scene


func _update_pause() -> void:
	_pause.visible = flow.is_halted()
	var missing := flow.missing_player()
	if missing < 0:
		_pause_text.text = "Pokračovat jde z kteréhokoli telefonu."
	else:
		_pause_text.text = "Čekáme, až se %s vrátí na příjem." % _name(missing)


func _name(player: int) -> String:
	return flow.player_name(player)


func _names() -> Array[String]:
	return [_name(0), _name(1)]


# --- Události ---

func _play(events: Array[Dictionary]) -> void:
	_events.play(events)
	_send_views()


func _say(key: String, player := 0) -> void:
	_hud.say(_bongo.line(key, _name(player), _name(1 - player), _map()))


func _map() -> String:
	return flow.state.settings.get("map", "")


## Ve Valhale se na vrcholu otevírá brána a je po hře.
func _top_text(first: bool) -> String:
	if _map() in GameFlow.RACE_MAPS:
		return "Brány se otevírají! +1 Palice"
	return "Vrchol! +1 Palice" if first else "Vrchol. Pozdě, ale přece."


func _pause_for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _handlers() -> Dictionary:
	return {
		"figurka": func(_e):
			if flow.phase == "poradi":
				_screen.refresh(flow.state)
				await _pause_for(1.2)
				_place_pawns(),
		"poradi": func(e):
			_hud.show_title("")
			await _dice.throw(CubeDie.new(), e.value, "%s: %d" % [_name(e.player), e.value], 0.7),
		"poradi_remiza": func(_e):
			_hud.show_title("Stejně. Znovu!")
			await _pause_for(1.2),
		"zacina": func(e):
			_hud.show_title("Začíná %s" % _name(e.player), Ui.PLAYER[e.player])
			await _pause_for(1.6),
		"kolo": func(_e):
			_refresh_hud()
			if randf() < 0.5:
				_say("kolo"),
		"hod": func(e):
			_hud.show_title("")
			_hud.hush()
			_hill.follow(e.player)
			await _dice.throw(CubeDie.new(), e.value, str(e.value), 0.5)
			if e.value == 1 or e.value == 6:
				_say("hod_nizky" if e.value == 1 else "hod_vysoky", e.player),
		"posun": func(e):
			await _hill.walk(e.player, e.from, e.to),
		"nakup": func(e):
			_refresh_hud()
			_hill.pawn(e.player).celebrate()
			_hud.show_title("Zlatá palice!", Ui.GOLD)
			_say("nakup", e.player)
			await _pause_for(2.0),
		"bez_nakupu": func(e):
			_hud.show_title("")
			_say("bez_nakupu" if e.missing == 0 else "bez_penez", e.player)
			await _pause_for(1.2),
		"mytne": func(e):
			_refresh_hud()
			_hud.show_title("Mýtné: %d prachy" % e.amount if e.amount > 1 else "Mýtné: 1 prach",
					Ui.PLAYER[e.player])
			_say("mytne", e.player)
			await _pause_for(2.2),
		"pole": _on_field,
		"vrchol": func(e):
			_refresh_hud()
			_hud.show_title(_top_text(e.first), Ui.GOLD)
			if e.first:
				_say("vrchol", e.player)
			var since := Time.get_ticks_msec()
			await _hill.arrive(e.player)
			await _pause_for(maxf(1.2, 3.0 - (Time.get_ticks_msec() - since) / 1000.0)),
		"huliva": func(e):
			_hud.show_title("")
			await _dice.throw(TetraDie.new(), e.value, _puffs_text(e.value), 1.4)
			_refresh_hud()
			_say("huliva_%d" % e.value, e.player),
		"suchy_trest": func(e):
			_say("suchy_trest", e.player)
			_hud.show_title(e.text)
			await _pause_for(1.5),
		"rvacka": func(e):
			_hill.follow(-1)
			_hud.show_title("")
			var titles: Array[String] = []
			for id in MinigameRegistry.pool(flow.state.settings.get("map", ""), _bot != null):
				titles.append(MinigameRegistry.create(id).info().title)
			var draw := DrawScreen.new(titles, e.info.title, e.stake)
			_show(draw)
			_say("rvacka" if e.stake != "rozstrel" else "rozstrel")
			await draw.run(),
		"vysledek": _on_result,
		"aktivita": func(e):
			_hud.show_title("Aktivita: " + e.info.title, Ui.PLAYER[e.player])
			_say("aktivita", e.player)
			await _pause_for(1.8),
		"aktivita_konec": func(e):
			_hud.visible = false
			_hud.show_title("")
			_hud.hush()
			_refresh_hud()
			var s := SoloResultScreen.new(e, flow.state.players[e.player],
					_bongo.line("aktivita_vyhra" if e.points >= 2 else "aktivita_nic", _name(e.player), _name(1 - e.player)))
			_show(s)
			await s.run()
			_show(null)
			_hud.visible = true,
		"finale": func(e):
			_hill.follow(-1)
			_hud.show_title("GONG!", Ui.GOLD)
			_say("finale")
			await _pause_for(3.0)
			_hud.show_title("")
			_hud.hush()
			var s := FinaleScreen.new(flow.state.players, MapKing.title(_map()))
			_show(s)
			await s.run(e.data),
		"vitez": func(e):
			_show(null)
			_hud.visible = true
			_refresh_hud()
			_hill.follow(e.player)
			_hill.pawn(e.player).celebrate()
			_hud.show_title("%s: %s" % [MapKing.title(_map()), _name(e.player)], Ui.GOLD)
			_say("vitez", e.player)
			await _pause_for(5.0),
	}


func _on_field(e: Dictionary) -> void:
	_refresh_hud()
	match e.field:
		"vyplata":
			_hud.show_title("+%d prachy" % e.amount, Ui.LEAF)
		"pokuta":
			_hud.show_title("Pokuta %d" % e.amount if e.amount != 0 else "Pokuta, ale není z čeho", Ui.ROSE)
		"huliva":
			_hud.show_title("Políčko Huliva", Ui.EMBER)
	if e.field == "pokuta" and flow.state.players[e.player].money == 0:
		_say("bankrot", e.player)
	else:
		_say("huliva_pole" if e.field == "huliva" else e.field, e.player)
	await _pause_for(1.8)


func _on_result(e: Dictionary) -> void:
	_hud.visible = false
	_hud.show_title("")
	_hud.hush()
	_refresh_hud()
	var winner: int = maxi(e.result.get("winner", 0), 0)
	var key := "souboj_vyhra"
	if e.info.kind == "coop":
		key = "coop_uspech" if e.result.success else "coop_prohra"
	elif e.result.winner == -1:
		key = "remiza"
	_show(ResultScreen.new(e, flow.state.players, _bongo.line(key, _name(winner), _name(1 - winner))))
	await _pause_for(4.2)
	_show(null)
	_hud.visible = true


static func _puffs_text(n: int) -> String:
	return "1 potah" if n == 1 else "%d potahy" % n
