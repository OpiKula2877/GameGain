extends SceneTree
## Vyfotí všechny obrazovky telefonu (405×720 a dlouhý 405×900) a PC (1600×900).
## godot --path . -s testy/ukazka_ui.gd -- --snimky=slozka [--jen=telefon|pc|<název obrazovky>]

const TALL := 900

var _dir := ""
var _only := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_dir = Main.option(args, "snimky", "build/ukazka_ui")
	_only = Main.option(args, "jen", "")
	DirAccess.make_dir_recursive_absolute(_dir)
	# Okno se zvětší až po chvíli, dřív by snímky měly černý okraj.
	for i in 120:
		root.size = Vector2i(1600, 900)
		await process_frame
		if i > 5 and root.get_texture().get_image().get_size() == Vector2i(1600, 900):
			break
	await _phones()
	await _pc()
	quit()


func _wanted(group: String, name: String) -> bool:
	return _only == "" or _only == group or _only == name


# --- Telefon ---

func _phones() -> void:
	# Fotí se v bodech displeje, tedy bez měřítka okna PC.
	var scale := root.content_scale_size
	root.content_scale_size = Vector2i(1600, 900)
	if _wanted("telefon", "pripojeni"):
		await _phone_shot("pripojeni", [{}, {found = true}])
	for name: String in UiSamples.phone_views():
		if _wanted("telefon", name):
			await _phone_shot(name, UiSamples.phone_views()[name])
	if _wanted("telefon", "pauza"):
		await _flat_shot("pauza", UiSamples.phone_views().pauza)
	for id in MinigameRegistry.ids():
		if _wanted("telefon", id):
			var views := GameSample.of(id).moments().map(func(m: Dictionary) -> Dictionary:
					return {screen = "minihra", id = id, game = m.phones[0], player = 0,
							landscape = MinigameRegistry.create(id).info().get("landscape", false)})
			await _phone_shot(id, views)
	root.content_scale_size = scale


## Všechny stavy jedné obrazovky vedle sebe, poslední navíc na dlouhém displeji.
func _phone_shot(name: String, views: Array) -> void:
	var row := Ui.row(12)
	root.add_child(row)
	views = views.slice(-3) if name == "pravidla" else views.slice(0, 3)
	var flat := views.filter(func(v: Dictionary) -> bool: return v.get("landscape", false))
	views = views.filter(func(v: Dictionary) -> bool: return not v.get("landscape", false))
	for i in views.size() + (0 if views.is_empty() else 1):
		var tall := i == views.size()
		_phone(row, name, views[mini(i, views.size() - 1)], Vector2(405, TALL if tall else 720))
	if not views.is_empty():
		await create_timer(0.7).timeout
		await _save("telefon_" + name, Rect2i(0, 0, mini((views.size() + 1) * 417, 1600), TALL))
	row.queue_free()
	await process_frame
	if not flat.is_empty():
		await _flat_shot(name, flat)


## Na šířku: běžný displej 720×405 a dlouhý 899×405 pod sebou.
func _flat_shot(name: String, views: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 1
	root.add_child(grid)
	_phone(grid, name, views[0], Vector2(720, 405))
	_phone(grid, name, views[-1], Vector2(899, 405))
	await create_timer(0.7).timeout
	await _save("telefon_%s_na_sirku" % name, Rect2i(0, 0, 899, 815))
	grid.queue_free()
	await process_frame


func _phone(parent: Control, name: String, view: Dictionary, display: Vector2) -> void:
	var box := Control.new()
	box.custom_minimum_size = display
	box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.clip_contents = true
	parent.add_child(box)
	var o := Ovladac.new()
	# Bez sítě a bez okna, jen vzhled.
	o.set_script(load("res://testy/ovladac_foto.gd"))
	box.add_child(o)
	Ui.fill(o)
	o.pose(name, view)


# --- PC ---

func _pc() -> void:
	var board := Board.generate(45, RandomNumberGenerator.new())
	var map := BoardMap.create("kopec", board)
	root.add_child(map)
	var s := UiSamples.state()
	map.set_pawns([s.players[0].pawn, s.players[1].pawn] as Array[String], [14, 11] as Array[int])
	var connect := func() -> Control:
		var c := ConnectScreen.new()
		c.set_seats([true, false])
		c.set_addresses(["192.168.1.20", "10.0.0.4"] as Array[String])
		return c
	await _pc_shot("pripojeni_pc", connect)
	await _pc_shot("nastaveni", func() -> Control: return SettingsScreen.new(true))
	# Třetí karta zatím nemá mapu, fotí se jen kvůli rozvržení.
	await _pc_shot("nastaveni_tri_mapy", func() -> Control: return SettingsScreen.new(true, (SettingsScreen.MAPS as Array) + [
			{id = "valhala", name = "Schody do Valhaly", image = "mapa_valhala", rule = "První na vrcholu vyhrává celou partii"}]))
	await _pc_shot("figurky_pc", func() -> Control: return PawnsScreen.new(), func(c: PawnsScreen) -> void: c.refresh(s))
	for spec: Array in [["mapa", "Hraje Trpaslík Zdenda", Ui.PLAYER[0], "Šestka. Statistika se omlouvá."],
			["mapa_stanek", "Trpaslík Zdenda u stánku: do Palice chybí 5", Ui.PLAYER[0], "Na dluh? Tady? Obchodník taky není z cukru."],
			["mapa_trest", Data.read("suche_tresty")[0], Ui.CREAM, "Dálniční známka neplatí. Babka Bonga platí. Bylo tu obsazeno a teď je tu poplatek."]]:
		var hud := func() -> Control:
			var h := Hud.new()
			h.refresh(s)
			return h
		await _pc_shot(spec[0], hud, func(h: Hud) -> void:
				h.show_title(spec[1], spec[2])
				h.say(spec[3]))
	await _pc_shot("los", func() -> Control: return DrawScreen.new(_titles(), "Minové pole", "vsechno"),
			func(c: DrawScreen) -> void: c.run(), [0.5, 2.1])
	await _pc_shot("los_rozstrel", func() -> Control: return DrawScreen.new([] as Array[String], "Šerif", "rozstrel"))
	for id in ["serif", "telepatie"]:
		var rules := func() -> Control:
			var scene: SceneScreen = MinigameRegistry.pc_screen(id)
			scene.set_cast(["zdenda", "babka"] as Array[String], [s.players[0].name, s.players[1].name] as Array[String])
			return RulesScreen.new(MinigameRegistry.create(id).info(), "prachy", s.players, scene)
		await _pc_shot("pravidla_" + id, rules, func(c: RulesScreen) -> void: c.set_waiting([s.players[1].name]))
	for r: Array in [["vyhra", "duel", {winner = 0}, "vsechno", [10, 2], [1, 0]], ["remiza", "duel", {winner = -1}, "prachy", [5, 5]],
			["spolu", "coop", {success = true}, "prachy", [8, 8]], ["prusvih", "coop", {success = false}, "huliva", [0, 0]]]:
		var e := {info = {title = "Telepatie" if r[1] == "coop" else "Minové pole", kind = r[1]}, result = r[2], stake = r[3], gains = r[4]}
		if r.size() > 5:
			e.clubs = r[5]
		await _pc_shot("vysledek_" + r[0], func() -> Control: return ResultScreen.new(e, s.players, "Trpaslík Zdenda vítězí. Babka Bonga si jde sednout do kouta."), Callable(), [1.2])
	for points in [0, 2, 3]:
		var solo := {player = 1, info = {title = "Automat", kind = "solo"}, points = points, amount = points * 2}
		await _pc_shot("aktivita_%d" % points, func() -> Control: return SoloResultScreen.new(solo, s.players[1], "Automat zabliká a tváří se, že tě nezná."),
				func(c: SoloResultScreen) -> void: c.run(), [1.6])
	var solo_info: Dictionary = MinigameRegistry.create("serif").info().merged({kind = "solo", title = "Automat"}, true)
	await _pc_shot("pravidla_solo", func() -> Control: return RulesScreen.new(solo_info, "prachy", s.players),
			func(c: RulesScreen) -> void: c.set_waiting([s.players[1].name]))
	await _pc_shot("finale_pc", func() -> Control: return FinaleScreen.new(s.players),
			func(c: FinaleScreen) -> void: c.run(UiSamples.finale()), [1.0, 5.5, 4.0])
	await _pc_shot("statistiky_pc", func() -> Control: return StatsScreen.new(s, 0))
	var pause := func() -> Control:
		var c := PcScreen.new(800.0, 0.94)
		var sign := Ui.sign("PAUZA", 170, Ui.GOLD)
		sign.dead = [3]
		c.column.add_child(sign)
		c.column.add_child(Ui.label("Čekáme, až se Babka Bonga vrátí na příjem.", 30))
		return c
	await _pc_shot("pauza_pc", pause)
	await _pc_shot("scena", _scene_with_hud, _fill_scene_hud, [1.0])
	await _pc_shot("scena_verdikt", _scene_with_hud, func(c: SceneScreen) -> void:
			_fill_scene_hud(c)
			c.score(1, 14, 0)
			c.verdict("Trpaslík Zdenda", Ui.PLAYER[0]), [1.0])
	map.queue_free()


func _scene_with_hud() -> Control:
	var scene: SceneScreen = MinigameRegistry.pc_screen("minove_pole")
	scene.set_cast(["zdenda", "babka"] as Array[String], ["Trpaslík Zdenda", "Babka Bonga"] as Array[String])
	return scene


func _fill_scene_hud(c: SceneScreen) -> void:
	c.title("Kdo má víc bodů, než má strachu?")
	c.clock(17.0, 45.0)
	c.corner(0, "hledá")
	c.corner(1, "")
	c.score(0, 2, 3)
	c.score(1, 1, 3)
	c.note("Mince je bod, mina bere všechno.")


func _titles() -> Array[String]:
	var out: Array[String] = []
	for id in MinigameRegistry.ids():
		out.append(MinigameRegistry.create(id).info().title)
	return out


func _pc_shot(name: String, make: Callable, after := Callable(), waits: Array = [0.9]) -> void:
	if not _wanted("pc", name):
		return
	var screen: Control = make.call()
	root.add_child(screen)
	if after.is_valid():
		after.call(screen)
	for i in waits.size():
		await create_timer(waits[i]).timeout
		await _save("pc_" + name + ("" if waits.size() == 1 else "_%d" % i), Rect2i(0, 0, 1600, 900))
	screen.queue_free()
	await process_frame


func _save(name: String, area: Rect2i) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().get_region(area).save_jpg("%s/%s.jpg" % [_dir, name], 0.92)
	print(name)
