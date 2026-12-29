extends SceneScreen
## Hospoda U Kapra: oprýskaný automat, u výčepu štamgasti a tři válce, na které kouká celý lokál.

const SIZE := 1.75
const WORDS := ["CINK!", "CVAK!", "KLAP!"]
const ENDS := ["Automat děkuje za příspěvek.", "Dva stejné. Aspoň na pivo.", "Tři stejné!", "TŘI KORUNY!"]
const MACHINE := Vector3(0.7, 0, 0)

var _view := {}
var _reels: Array[SlotReel] = []
var _buttons: Array[StandardMaterial3D] = []
var _over := false


func _build() -> void:
	look(Vector3(0.1, 2.75, 6.9), Vector3(0.1, 1.98, 0))
	Look.add_indoor(world, Color("9a7ab8"), 0.55)
	_room()
	Look.add(world, "automat_skrin", MACHINE)
	for i in 3:
		var reel := SlotReel.new()
		reel.position = MACHINE + Vector3(-0.62 + 0.62 * i, 2.1, -0.08)
		world.add_child(reel)
		_reels.append(reel)
		var knob := Shapes.add(world, Shapes.cone(0.15, 0.13, 0.1), Ui.ROSE, MACHINE + Vector3(-0.62 + 0.62 * i, 1.47, 0.84), Vector3.ZERO, 1.2)
		_buttons.append(knob.material_override)
	lamp(MACHINE + Vector3(0, 2.3, 1.5), Color("ffe2a8"), 0.35, 2.6)
	crowd([Vector3(3.0, 0, -0.5), Vector3(4.2, 0, 0.1), Vector3(-1.6, 0, -1.6), Vector3(-4.7, 0, -0.4)], 0.0, 1.55)
	for f in fans:
		f.rotation.y = -0.18 * f.position.x


func _room() -> void:
	Look.plate(world, "dlazba", Vector2(20, 12), 0.5, Color("8a5f58"))
	var wall := Look.plate(world, "omitka", Vector2(20, 7), 0.6, Color("7d4a5e"))
	wall.rotation.x = PI / 2.0
	wall.position = Vector3(0, 3.5, -3.0)
	var wood := Shapes.box(Vector3(20, 1.5, 0.1))
	Shapes.add(world, wood, Color.WHITE, Vector3(0, 0.75, -2.96)).material_override = Look.world_surface("drevo", 0.8, Color("a5673f"))
	Shapes.add(world, Shapes.box(Vector3(20, 0.1, 0.16)), Color("5a2f20"), Vector3(0, 1.52, -2.94))
	Look.add(world, "automat_pult", Vector3(-3.7, 0, -1.15), 0.12)
	Look.add(world, "neon_pivo", Vector3(3.6, 3.0, -2.85), 0.0, 1.2)
	spot(Vector3(-1.5, 6.0, 5.0), Vector3(0, 1.4, 0), Color("ffdcae"), 7.0, 38.0)
	lamp(Vector3(-3.8, 3.6, 0.8), Color("ffb45e"), 2.6, 6.0)
	lamp(Vector3(3.8, 3.2, -1.2), Color("ff5fa8"), 2.2, 5.0)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		actor(view.player, Vector3(-1.55, 0, 1.25), 1.15, SIZE)
		corner(view.player, "")
		title("Automat")
		for i in 3:
			_reels[i].fill(view.strips[i])
			_reels[i].turn(view.pos[i], false, 0.0)
	clock(view.left if view.phase == "hra" else -1.0, 14.0)
	countdown(view.left if view.phase == "priprava" else 0.0, "ZASTAV!")
	var on := _next()
	for i in 3:
		var lit: bool = i == on and view.phase == "hra"
		_buttons[i].emission_energy_multiplier = 2.6 if lit else 0.25
		if news("stop%d" % i, view.stopped[i]):
			_stop(i)
	note("Tři koruny berou všechno." if view.phase == "hra" and on == 0 else "")
	if view.phase in ["vysledek", "konec"] and not _over:
		_over = true
		_finish()


func _next() -> int:
	return _view.stopped.find(-1)


func _stop(i: int) -> void:
	var at := _reels[i].position + Vector3(0, 0.3, 0.9)
	var symbol: int = _view.stopped[i]
	var crown: bool = symbol == _view.crown
	var same: bool = _view.stopped.count(symbol) > 1
	pop(at, "KORUNA!" if crown else ("STEJNÝ!" if same else WORDS[i]), Ui.GOLD if crown else (Ui.LEAF if same else Ui.CREAM), 0.2)
	Look.burst(world, at + Vector3(0, -0.5, 0), [Color("fff1cf"), Ui.GOLD] as Array[Color], 14, 2.0, 0.05, true, 0.4)
	shake(0.25)
	pawns[0].squash(0.4)
	pawns[0].reach("vpred", 0.08)


func _finish() -> void:
	var points: int = _view.points
	present({points = points}, ENDS[points] if not _view.stopped.has(-1) or points > 0 else "Automat se nudil.")
	for i in 3:
		var symbol: int = _view.stopped[i]
		if points > 0 and _view.stopped.count(symbol) > 1:
			_reels[i].light(_view.strips[i].find(symbol), Ui.GOLD, 0.35)
	if points > 0:
		shake(0.3 * points)
		_coins([0, 8, 22, 50][points])


## Mince se sypou do misky a kolem.
func _coins(count: int) -> void:
	for i in count:
		var coin := Look.shadowless(Look.add(world, "mince", MACHINE + Vector3(_random.randf_range(-0.5, 0.5), 0.55, 0.55), _random.randf() * TAU, 0.3))
		coin.visible = false
		var to := MACHINE + Vector3(_random.randf_range(-1.9, 1.9), 0.04, _random.randf_range(1.0, 2.6))
		var t := create_tween()
		t.tween_interval(i * 1.2 / count)
		t.tween_callback(coin.show)
		t.tween_property(coin, "position:y", 0.95, 0.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(coin, "position:x", lerpf(coin.position.x, to.x, 0.4), 0.16)
		t.parallel().tween_property(coin, "position:z", lerpf(coin.position.z, to.z, 0.4), 0.16)
		t.tween_property(coin, "position", to, 0.28).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		t.parallel().tween_property(coin, "rotation:x", TAU, 0.28)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for i in 3:
		_reels[i].turn(_view.pos[i], _view.stopped[i] >= 0, delta)
