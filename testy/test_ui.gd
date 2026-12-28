extends TestCase
## Prvky rozhraní a rozměry obrazovek telefonu.

const CONTROLS: Array[String] = ["joystick", "tlacitko", "podrzeni", "svih", "tah", "naklon", "vyber", "kolecko",
		"posuvnik", "klepani"]
## Skutečné displeje v bodech, od malého po dlouhý.
const SCREENS: Array[Vector2i] = [Vector2i(360, 640), Vector2i(412, 915), Vector2i(360, 800), Vector2i(1080, 2400), Vector2i(800, 1280)]


func test_pieces_are_valid_nodes() -> void:
	var pieces: Array[Control] = [Ui.label("a"), Ui.heading("a"), Ui.number("1"), Ui.picture("mince"), Ui.portrait("bob", 90.0),
			Ui.badge("Spolu", Ui.LEAF), Ui.kind_badge("duel"), Ui.money(3), Ui.clubs(2), Ui.puffs(1), Ui.timer(), Ui.pips(),
			Ui.controls(["joystick", "tlacitko"]), Ui.button("Jo"), Ui.tile("gauc"), Ui.panel(Ui.label("a")),
			Ui.neon_panel(Ui.label("a")), Ui.sign("HULIVA"), Ui.column(), Ui.row(), Ui.spacer(), Backdrop.create()]
	for c in pieces:
		tree.root.add_child(c)
	await tree.process_frame
	for c in pieces:
		ok(is_instance_valid(c) and c.is_inside_tree())
		c.queue_free()


func test_kind_badge_knows_every_kind() -> void:
	var texts := {duel = "Proti sobě", coop = "Spolu", solo = "Jen pro jednoho"}
	for kind: String in texts:
		var b := Ui.kind_badge(kind)
		ok(b.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == texts[kind]), kind)
		b.free()


func test_pictures_exist() -> void:
	for name in CONTROLS:
		ok(Ui.picture("ovladani_" + name).texture != null, name)
		ok(Ui.CONTROLS.has(name), "popis " + name)
	for p: Dictionary in Data.read("postavy"):
		ok(Ui.picture("portret_" + p.id).texture != null, p.id)
	for name in ["mince", "palice", "brko", "kostka", "ctyrsten", "koukej", "hvezda", "kaktus", "houba", "konopi", "revolver", "gauc",
			"mina", "sud", "cednik", "koule", "baret", "lucerna", "chata", "kapr", "babka", "kamen"]:
		ok(Ui.picture(name).texture != null, name)


func test_pictures_are_small() -> void:
	for file in DirAccess.get_files_at("res://ui/obrazky"):
		if file.ends_with(".webp") and not file.begins_with("mapa_"):
			var limit := 40 if file.begins_with("portret_") else 15
			ok(FileAccess.get_file_as_bytes("res://ui/obrazky/" + file).size() <= limit * 1024, file)


func test_phone_code_stays_out_of_pc_assets() -> void:
	for dir in ["res://ui/", "res://ovladac/", "res://ovladac/screens/"]:
		for file in DirAccess.get_files_at(dir):
			if file.ends_with(".gd"):
				var code := FileAccess.get_file_as_string(dir + file)
				ok(not code.contains("res://assets") and not code.contains("res://herna"), dir + file)


func test_counter_and_portrait_change() -> void:
	var c := Ui.money(3)
	tree.root.add_child(c)
	c.value = 12
	c.prefix = "+"
	eq(c._number.text, "+12")
	c.queue_free()
	var w := Ui.portrait("bob", 90.0)
	tree.root.add_child(w)
	w.blind = true
	ok(not w._face.visible)
	w.blind = false
	w.set_pawn("nikdo")
	ok(w._face.texture == null)
	w.queue_free()
	eq(Ui.pawn_of("Kapr Karel"), "kapr")
	eq(Ui.pawn_of("Nikdo"), "")


func test_long_words_shrink() -> void:
	for c: Control in [Ui.heading("NEJNEOBHOSPODAŘOVÁVATELNĚJŠÍ", 44), Ui.button("NEOBHOSPODAŘOVÁVATELNÝ")]:
		tree.root.add_child(c)
		c.size = Vector2(300, 100)
		await tree.process_frame
		var font := c.get_theme_font("font")
		var wide := font.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x
		ok(wide <= 300.0, "%s %d" % [c.text, wide])
		c.text = "Ano"
		await tree.process_frame
		await tree.process_frame
		ok(c.get_theme_font_size("font_size") >= 26, "krátký text má zase plnou velikost")
		c.queue_free()


func test_disabled_button_keeps_its_colour_when_locked() -> void:
	var b: ChunkyButton = Ui.button("Jo")
	b.paint_locked(Ui.GOLD)
	eq((b.get_theme_stylebox("disabled") as ChunkyBox)._face.bg_color, Ui.GOLD)
	b.free()


func test_phone_screens_fit_every_display() -> void:
	for real in SCREENS:
		for name: String in UiSamples.phone_views():
			for view: Dictionary in UiSamples.phone_views()[name]:
				var area := Ovladac.logical_size(real)
				var s: PhoneScreen = Ovladac.SCREENS[name].new()
				if view.get("landscape", false):
					area = Ovladac.logical_size(Vector2i(real.y, real.x))
				await _check_fit(s, area, "%s %s %s" % [name, area, view], view.merged({player = 0}))


func test_connect_screen_fits_even_with_keyboard() -> void:
	for real in SCREENS:
		for keyboard in [0.0, 290.0]:
			var s: PhoneScreen = Ovladac.ConnectScreen.new()
			s.add_host("192.168.1.20", "OBYVAK-PC")
			await _check_fit(s, Ovladac.logical_size(real) - Vector2(0, keyboard), "připojení %s %s" % [real, keyboard], {})


func test_minigames_fit_every_display() -> void:
	for real in [Vector2i(360, 640), Vector2i(412, 915)]:
		for id in games():
			for m: Dictionary in GameSample.of(id).moments():
				var s: PhoneScreen = Ovladac.SCREENS["minihra"].new()
				var held: Vector2i = Vector2i(real.y, real.x) if MinigameRegistry.create(id).info().get("landscape", false) else real
				await _check_fit(s, Ovladac.logical_size(held), "%s %s" % [id, held], {id = id, player = 0, game = m.phones[0]})


func test_pause_fits_on_its_side() -> void:
	for real in SCREENS:
		for view: Dictionary in UiSamples.phone_views().pauza:
			var s: PhoneScreen = Ovladac.SCREENS.pauza.new()
			await _check_fit(s, Ovladac.logical_size(Vector2i(real.y, real.x)), "pauza na šířku %s" % real, view)


## Kreslené písmo nikdo jiný nedrží. Kdyby se uvolnilo, zbudou po písmenech obdélníky.
func test_sign_font_stays_loaded() -> void:
	var id := Ui.sign_font().get_instance_id()
	await tree.process_frame
	ok(is_instance_id_valid(id), "písmo štítů zůstává v paměti")


## Celá obrazovka i s pauzou, jak ji vidí hráč.
func test_pause_button_never_covers_content() -> void:
	var o := _phone()
	for name: String in UiSamples.phone_views():
		for view: Dictionary in UiSamples.phone_views()[name]:
			o._on_view(view.merged({screen = name, step = 1, player = 1, can_pause = true}))
			o.size = Vector2(720, 405) if o._landscape else Vector2(405, 720)
			await tree.process_frame
			await tree.process_frame
			for c: Control in _shown(o._screen):
				ok(not c.get_global_rect().grow(-1.0).intersects(o._pause.get_global_rect()), "%s: %s" % [name, c])
	_hang_up(o)


func test_joystick_games_turn_the_phone() -> void:
	var o := _phone()
	var window := tree.root
	var rules: Dictionary = UiSamples.phone_views().pravidla[1].merged({screen = "pravidla", step = 2, player = 0})
	var wide := Vector2i(720, 405)
	o._on_view({screen = "cekej", step = 1})
	eq(window.content_scale_size, Ovladac.BASE_SIZE)
	o._on_view(rules)
	eq(window.content_scale_size, wide, "na šířku už při pravidlech")
	# Opakovaný pohled už do okna nesahá.
	window.content_scale_size = Vector2i(1, 1)
	o._on_view(rules)
	eq(window.content_scale_size, Vector2i(1, 1), "opakovaný pohled neotáčí")
	o._on_view({screen = "pauza", step = 2, waiting_for = ""})
	eq(o._landscape, true, "pauza drží šířku")
	o._on_view(rules.merged({step = 3}, true))
	eq(o._landscape, true)
	o._on_view({screen = "cekej", step = 4})
	eq(window.content_scale_size, Ovladac.BASE_SIZE, "mapa zase na výšku")
	o._on_view(rules)
	o._leave()
	eq(window.content_scale_size, Ovladac.BASE_SIZE, "hledání PC je na výšku")
	_hang_up(o)


func test_flow_tells_phone_how_to_hold() -> void:
	var flow := GameFlow.new(UiSamples.state(), func(_id: String) -> Minigame: return WideGame.new(), ["falesna"] as Array[String])
	flow.stake = "prachy"
	flow._open_minigame("falesna")
	eq(flow.view_for(0).landscape, true)
	for p in 2:
		flow.act(p, {a = "pripraven", step = flow.step})
	eq([flow.view_for(1).screen, flow.view_for(1).landscape], ["minihra", true])
	flow = GameFlow.new(UiSamples.state(), MinigameRegistry.create, MinigameRegistry.ids())
	flow.stake = "prachy"
	flow._open_minigame("serif")
	eq(flow.view_for(0).landscape, false)


class WideGame extends FakeMinigame:
	func info() -> Dictionary:
		return super().merged({landscape = true})


func test_notch_moves_to_the_side() -> void:
	eq(Ovladac.safe_margins(Rect2i(0, 80, 1080, 2320), Vector2i(1080, 2400), 0), {left = 0, top = 30, right = 0, bottom = 0})
	eq(Ovladac.safe_margins(Rect2i(80, 0, 2320, 1080), Vector2i(2400, 1080), 0), {left = 30, top = 0, right = 0, bottom = 0})
	eq(Ovladac.safe_margins(Rect2i(0, 0, 2320, 1080), Vector2i(2400, 1080), 0), {left = 0, top = 0, right = 30, bottom = 0})


func _phone() -> Ovladac:
	var o := Ovladac.new()
	o.net = Net.new()
	tree.root.add_child(o.net)
	tree.root.add_child(o)
	o.size = Vector2(405, 720)
	return o


func _hang_up(o: Ovladac) -> void:
	o._discovery.stop()
	o._set_landscape(false)
	o.net.queue_free()
	o.queue_free()


func _check_fit(s: PhoneScreen, area: Vector2, what: String, view: Dictionary) -> void:
	var holder := Control.new()
	holder.theme = Ui.theme()
	tree.root.add_child(holder)
	holder.size = area
	Ui.fill(s)
	holder.add_child(s)
	s.set_room(area)
	if not view.is_empty():
		s.show_view(view)
	for i in 3:
		await tree.process_frame
	var display := Rect2(Vector2.ZERO, area).grow(1.0)
	for c in _shown(s):
		ok(display.encloses(c.get_global_rect()), "%s: %s %s mimo displej" % [what, c.get_class(), c.get_global_rect()])
	holder.queue_free()


func _shown(root: Node) -> Array[Control]:
	var out: Array[Control] = []
	for c: Control in root.find_children("*", "Control", true, false):
		if c.is_visible_in_tree() and c.size.x > 0.0 and c.size.y > 0.0 and not c.get_script() == Backdrop:
			out.append(c)
	return out


func test_rules_view_names_controls() -> void:
	var flow := GameFlow.new(UiSamples.state(), MinigameRegistry.create, MinigameRegistry.ids())
	flow._open_minigame("serif")
	flow.stake = "prachy"
	eq(flow.view_for(0).controls, ["klepani"])
