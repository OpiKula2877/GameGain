extends TestCase
## Obrazovky PC: rozvržení, výběr mapy, výsledek a popisky nad scénou.


## Výběr mapy je z jednoho seznamu, třetí karta se musí vejít bez zásahu do obrazovky.
func test_settings_have_room_for_a_third_map() -> void:
	var three: Array = (SettingsScreen.MAPS as Array) + [{id = "valhala", name = "Schody do Valhaly", image = "mapa_valhala",
			rule = "První na vrcholu vyhrává celou partii"}]
	for list: Array in [SettingsScreen.MAPS, three]:
		var s := SettingsScreen.new(true, list)
		tree.root.add_child(s)
		s.set_anchors_preset(Control.PRESET_TOP_LEFT)
		s.size = Vector2(1280, 720)
		for i in 3:
			await tree.process_frame
		eq(s.maps.size(), list.size())
		ok(s.maps.sidliste.button_pressed, "sídliště je výchozí")
		for c in _shown(s.column):
			ok(Rect2(0, 0, 1280, 720).grow(1.0).encloses(c.get_global_rect()), "%d mapy: %s %s" % [list.size(), c, c.get_global_rect()])
		s.queue_free()


func test_result_shows_clubs_only_when_awarded() -> void:
	var s := UiSamples.state()
	var e := {info = {title = "Šerif", kind = "duel"}, stake = "prachy", gains = [10, 2], result = {winner = 0}}
	var plain := ResultScreen.new(e, s.players)
	eq(plain.clubs_shown(), [0, 0], "bez klíče clubs se nic neukáže")
	plain.free()
	var rich := ResultScreen.new(e.merged({clubs = [1, 0]}), s.players)
	eq(rich.clubs_shown(), [1, 0])
	rich.free()
	# Nula prachů nic neříká, hláška moderátora patří na obrazovku.
	var dry := ResultScreen.new(e.merged({gains = [0, 2]}, true), s.players, "Kapr si jde sednout do kouta.")
	eq([dry._gains[0].visible, dry._gains[1].visible], [false, true])
	ok(dry.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "Kapr si jde sednout do kouta."))
	dry.free()


## Aktivitu hraje jeden, druhý jen fandí a „Připraveno“ u sebe nikdy neuvidí.
func test_solo_rules_show_one_player_and_one_fan() -> void:
	var s := UiSamples.state()
	var info: Dictionary = MinigameRegistry.create("serif").info().merged({kind = "solo"}, true)
	var r := RulesScreen.new(info, "prachy", s.players)
	r.set_waiting([s.players[1].name])
	eq([r._windows[0].state.text, r._windows[1].state.text], ["Fandí", "Čeká se"])
	r.set_waiting([])
	eq([r._windows[0].state.text, r._windows[1].state.text], ["Fandí", "Připraveno"])
	eq([r._windows[0].check.visible, r._windows[1].check.visible], [false, true])
	r.free()


func test_solo_result_lights_stars_by_points() -> void:
	var s := UiSamples.state()
	for points in 4:
		var e := {player = 1, info = {title = "Automat", kind = "solo"}, points = points, amount = points * 2}
		var r := SoloResultScreen.new(e, s.players[1], "Hezký pokus.")
		tree.root.add_child(r)
		r.show_all()
		eq(r.stars_lit(), points)
		eq(r._gain.visible, points > 0, "nula prachů se neukazuje")
		eq(r._gain.value, points * 2)
		r.queue_free()


func test_ready_check_sits_on_the_portrait() -> void:
	var s := UiSamples.state()
	var r := RulesScreen.new(MinigameRegistry.create("serif").info(), "prachy", s.players)
	tree.root.add_child(r)
	r.set_waiting([])
	for i in 3:
		await tree.process_frame
	for w: Dictionary in r._windows:
		ok(w.check.get_parent().get_global_rect().grow(20.0).encloses(w.check.get_global_rect()), "fajfka %s" % w.check.get_global_rect())
	r.queue_free()


## Vpravo dole sedí tlačítko celé obrazovky.
func test_pc_screens_keep_the_fullscreen_corner_free() -> void:
	var s := UiSamples.state()
	var long := "Dálniční známka neplatí. Babka Bonga platí. Bylo tu obsazeno a teď je tu poplatek za parkování."
	var connect := ConnectScreen.new()
	connect.set_addresses(["192.168.1.20", "10.0.0.4", "172.16.0.12"] as Array[String])
	var pawns := PawnsScreen.new()
	pawns.refresh(s)
	var hud := Hud.new()
	hud.refresh(s)
	hud.show_title(long)
	hud.say(long)
	var scene := SceneHud.new()
	scene.title("Kdo má víc bodů?")
	scene.note(long)
	var e := {info = {title = "Šerif", kind = "duel"}, stake = "vsechno", gains = [10, 2], result = {winner = 0}, clubs = [1, 1]}
	var all := {pripojeni = connect, nastaveni = SettingsScreen.new(true), figurky = pawns, mapa = hud, minihra = scene,
			los = DrawScreen.new(["Šerif"] as Array[String], "Šerif", "vsechno"), vysledek = ResultScreen.new(e, s.players),
			pravidla = RulesScreen.new(MinigameRegistry.create("minove_pole").info(), "vsechno", s.players),
			finale = FinaleScreen.new(s.players), statistiky = StatsScreen.new(s, 0)}
	var corner := Rect2(1200, 640, 80, 80)
	for name: String in all:
		var screen: Control = all[name]
		tree.root.add_child(screen)
		screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		screen.size = Vector2(1280, 720)
		for i in 3:
			await tree.process_frame
		for c in _shown(screen):
			if c is Label or c is BaseButton or c is PanelContainer or c is TextureRect:
				ok(not c.get_global_rect().grow(-1.0).intersects(corner), "%s: %s %s" % [name, c.get_class(), c.get_global_rect()])
		screen.queue_free()


func test_scene_hud_leaves_the_middle_free() -> void:
	var hud := SceneHud.new()
	tree.root.add_child(hud)
	hud.size = Vector2(1280, 720)
	hud.title("Kdo má víc bodů, než má strachu?")
	hud.clock(17.0, 45.0)
	for words in ["Mince je bod, mina bere všechno.", "Tohle je naschvál dlouhá poznámka, která se musí zalomit na dva řádky, protože se na jeden prostě nevejde ani náhodou.", "Krátce."]:
		hud.note(words)
		for i in 3:
			await tree.process_frame
		ok(hud._title_box.get_global_rect().end.y < 160.0, "titulek %s" % hud._title_box.get_global_rect())
		ok(hud._note_box.get_global_rect().position.y > 590.0, "poznámka %s" % hud._note_box.get_global_rect())
		ok(hud._note_box.get_global_rect().end.y <= 720.0, "poznámka v obraze")
	hud.queue_free()


func test_speaker_bubble_stays_on_screen() -> void:
	var hud := Hud.new()
	tree.root.add_child(hud)
	hud.size = Vector2(1280, 720)
	for words in ["Šestka.", "Dálniční známka neplatí. Babka Bonga platí. Bylo tu obsazeno a teď je tu poplatek.", "Nic."]:
		hud.say(words)
		for i in 3:
			await tree.process_frame
		var speech: Rect2 = hud._line.get_parent().get_global_rect()
		ok(speech.end.y <= 712.0 and speech.position.y > 500.0, "bublina %s" % speech)
	hud.queue_free()


func test_settings_offer_both_maps() -> void:
	var s := SettingsScreen.new(false)
	tree.root.add_child(s)
	var chosen := {}
	s.start.connect(func(v: Dictionary): chosen.merge(v, true))
	eq(s.maps.keys(), ["sidliste", "kopec"])
	s.begin()
	eq(chosen.get("map"), "sidliste", "výchozí mapa")
	s.maps.kopec.button_pressed = true
	s.begin()
	eq(chosen.map, "kopec")
	eq(SettingsScreen.MAPS.map(func(m: Dictionary) -> String: return m.id), ["sidliste", "kopec"])
	s.queue_free()


func test_minigame_scenes_survive_waiting_for_players() -> void:
	# Pravidla ukazují scénu ještě před prvním pohledem do hry.
	for id in games():
		var scene: SceneScreen = MinigameRegistry.pc_screen(id)
		scene.set_cast(["zdenda", "kapr"] as Array[String], ["Zdenda", "Karel"] as Array[String])
		var rules := RulesScreen.new(MinigameRegistry.create(id).info(), "prachy", UiSamples.state().players, scene)
		tree.root.add_child(rules)
		for i in 3:
			await tree.process_frame
		ok(not scene.hud.visible, id)
		eq(rules.release_scene(), scene)
		ok(scene.hud.visible)
		ok(scene.get_parent() == null)
		scene.free()
		rules.queue_free()
		await tree.process_frame


func test_scene_hud_score_and_clock() -> void:
	var hud := SceneHud.new()
	tree.root.add_child(hud)
	hud.corner(0, "Kapr Karel", "vede")
	hud.score(0, 2, 3)
	ok(hud._pips[0].visible)
	eq([hud._pips[0].points, hud._pips[0].need], [2, 3])
	hud.score(0, 14, 0)
	ok(not hud._pips[0].visible)
	eq(hud._numbers[0].text, "14")
	hud.score(0, 7, 12)
	eq(hud._numbers[0].text, "7/12")
	hud.score(0, -1, 0)
	ok(not hud._numbers[0].visible and not hud._pips[0].visible)
	hud.clock(12.0, 30.0)
	ok(hud._clock.is_visible_in_tree())
	hud.clock(-1.0, 30.0)
	ok(not hud._clock.is_visible_in_tree())
	hud.queue_free()


func test_result_names_winner_and_huliva_roller() -> void:
	var s := UiSamples.state()
	var base := {info = {title = "Šerif", kind = "duel"}, stake = "vsechno", gains = [10, 2]}
	eq(ResultScreen.verdict_text(base.merged({result = {winner = 0}}), s.players), "Vítěz: Trpaslík Zdenda")
	eq(ResultScreen.rollers(base.merged({result = {winner = 0}})), [1])
	eq(ResultScreen.rollers(base.merged({result = {winner = -1}})), [])
	eq(ResultScreen.rollers(base.merged({result = {winner = 1}, stake = "prachy"}, true)), [])
	var coop := base.merged({info = {title = "Deka", kind = "coop"}, result = {success = false}}, true)
	eq(ResultScreen.rollers(coop), [0, 1])
	var shown := ResultScreen.new(coop, s.players)
	tree.root.add_child(shown)
	await tree.process_frame
	shown.queue_free()


func _shown(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in root.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.size.x > 0.0 and c.size.y > 0.0 and not c.get_script() == Backdrop:
			out.append(c)
	return out
