extends SceneScreen
## Každý má na pultu pizzu pod poklopem. Po odhalení se pizzy srazí uprostřed a zbude, co mají společné.

const Logic := preload("res://minihry/pizza/logic.gd")
const SIDE := 2.75
const TABLE := Vector3(0, Pizzeria.COUNTER + 0.1, 2.0)
const BOARD := Vector3(SIDE, Pizzeria.COUNTER, 2.0)
## Stojí na bedýnce, aby ze svěšené hlavy za pultem něco zbylo.
const COOK := Vector3(5.35, 0.4, -0.55)
const SIZE := 1.95

var _room: Pizzeria
var _pies: Array[PizzaPie] = []
var _covers: Array[Node3D] = []
var _boards: Array[Node3D] = []
var _common: PizzaPie
var _leftovers: Array[Node3D] = []
var _smoke: GPUParticles3D
var _phase := ""
var _index := -1
var _show: Tween


func _build() -> void:
	look(Vector3(0, 6.6, 9.6), Vector3(0, 1.95, 0))
	_room = Pizzeria.new()
	world.add_child(_room)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, _at(p, COOK), -side * 0.35, SIZE)
		_boards.append(Look.add(world, "pizza_prkenko", _at(p, BOARD), side * 0.45))
		var pie := PizzaPie.new()
		world.add_child(pie)
		_pies.append(pie)
		var cover := Look.add(world, "pizza_poklop", _at(p, BOARD))
		Look.paint(cover, Ui.PLAYER[p])
		_covers.append(cover)
	_common = PizzaPie.new()
	_common.position = TABLE
	_common.visible = false
	world.add_child(_common)
	crowd([Vector3(-3.5, 0, -2.9), Vector3(3.5, 0, -2.9), Vector3(-7.5, 0, -2.2), Vector3(7.5, 0, -2.2)] as Array[Vector3], 0.0, 1.5)
	spot(Vector3(0, 9.0, 8.0), Vector3(0, 1.2, 1.6), Color("fff0d4"), 4.2, 36.0)
	spot(Vector3(-6.0, 7.5, 6.5), Vector3(-5.0, 1.8, -0.5), Color("ffe0bc"), 3.4, 26.0, false)
	spot(Vector3(6.0, 7.5, 6.5), Vector3(5.0, 1.8, -0.5), Color("ffe0bc"), 3.4, 26.0, false)
	_cover_up()


func _at(player: int, place: Vector3) -> Vector3:
	return Vector3(-place.x if player == 0 else place.x, place.y, place.z)


## Výchozí stav: prázdné pizzy schované pod poklopy.
func _cover_up() -> void:
	if _show:
		_show.kill()
	for p in 2:
		_pies[p].clear()
		_pies[p].position = _at(p, BOARD) + Vector3(0, 0.1, 0)
		_pies[p].visible = false
		_pies[p].scale = Vector3.ONE
		_boards[p].visible = true
		_covers[p].visible = true
		_covers[p].position = _at(p, BOARD) + Vector3(0, 0.1, 0)
		_covers[p].rotation = Vector3.ZERO
	_common.visible = false
	for thing in _leftovers:
		thing.queue_free()
	_leftovers.clear()


func _update(view: Dictionary) -> void:
	var first := _phase == ""
	title("Pizza %d ze %d" % [view.index + 1, view.rounds], Ui.CREAM)
	clock(view.left if view.phase == "volba" else -1.0, view.total)
	for p in 2:
		corner(p, "objednáno" if view.answered[p] else "vybírá")
		if news("answered%d" % p, view.answered[p]) and view.answered[p] and view.phase == "volba":
			pawns[p].hop()
			_ding(p)
	if view.phase == "volba":
		note("Každý vybere 3 přísady. Počítají se jen ty společné.")
	if view.phase == _phase and view.index == _index:
		return
	_phase = view.phase
	_index = view.index
	match _phase:
		"volba":
			present({})
			verdict("")
			_room.light_lamps(view.points)
			_cover_up()
			for pawn in pawns:
				pawn.slump(false)
		"odhaleni":
			note("")
			_reveal(view.choices, view.points, view.gain)
		"konec":
			note("")
			_finish(view, first)


## Poklop cinkne, když je objednáno. Co je pod ním, to zatím neprozradí.
func _ding(p: int) -> void:
	var t := create_tween()
	for angle: float in [0.07, -0.05, 0.03, 0.0]:
		t.tween_property(_covers[p], "rotation:z", angle, 0.07)


# --- Odhalení ---

func _reveal(choices: Array, points: int, gain: int) -> void:
	_cover_up()
	_room.light_lamps(points - gain)
	for p in 2:
		_pies[p].visible = true
		_pies[p].lay(choices[p], 2, 0.72)
	_show = create_tween()
	_show.tween_interval(0.35)
	_show.tween_callback(_uncover)
	_show.tween_interval(2.1)
	for p in 2:
		_show.parallel().tween_property(_pies[p], "position:y", TABLE.y + 1.5 + 0.35 * p, 0.35).set_delay(2.1).set_ease(Tween.EASE_OUT)
	for p in 2:
		var slam := _show.tween_property(_pies[p], "position", TABLE, 0.38) if p == 0 else _show.parallel().tween_property(_pies[p], "position", TABLE, 0.38)
		slam.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_show.tween_callback(_merge.bind(choices, points, gain))


func _uncover() -> void:
	for p in 2:
		var cover := _covers[p]
		var away := create_tween().set_parallel()
		away.tween_property(cover, "position", cover.position + _at(p, Vector3(1.5, 7.0, -1.0)), 0.75).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		away.tween_property(cover, "rotation:z", (1.0 if p == 0 else -1.0) * 0.9, 0.75).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		_pies[p].sprinkle()
		pawns[p].reach("nahoru")
		if _pies[p].pieces.is_empty():
			pop(_at(p, BOARD) + Vector3(0, 0.9, 0.4), "NIC?", Ui.ROSE, 0.5)


func _merge(choices: Array, points: int, gain: int) -> void:
	var both := Logic.shared(choices[0], choices[1])
	shake(0.5)
	Look.burst(world, TABLE + Vector3(0, 0.3, 0), [Color("fff4df"), Color("ffe0a8")] as Array[Color], 60, 4.0, 0.1, false, 1.0)
	_throw_away(both)
	_set_common(both)
	_common.sprinkle(0.09)
	_common.scale = Vector3.ONE * 1.1
	create_tween().tween_property(_common, "scale", Vector3.ONE * 1.35, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_room.light_lamps(points)
	verdict(["Nic společného", "1 společná", "2 společné!", "Všechny tři!"][gain], [Ui.ROSE, Ui.GOLD, Ui.LEAF, Ui.LEAF][gain])
	for p in pawns:
		if gain >= 2:
			p.celebrate()
			p.reach("nahoru")
		elif gain == 1:
			p.reach("stranou")
			p.hop()
		else:
			p.slump()
	if gain >= 2:
		confetti(TABLE + Vector3(0, 1.0, 0))
		cheer(1.5)


## Uprostřed zůstane jedna velká pizza jen s tím, na čem se dvojice shodla.
func _set_common(both: Array) -> void:
	for p in 2:
		_pies[p].visible = false
		_boards[p].visible = false
	_common.visible = true
	_common.scale = Vector3.ONE * 1.35
	_common.lay(both, 1, 0.52, 1.18)


## Co si objednal jen jeden, odletí z pultu.
func _throw_away(both: Array) -> void:
	for p in 2:
		for kind: String in _pies[p].pieces:
			if both.has(kind):
				continue
			for i in 2:
				var thing := PizzaPie.thing(kind, 0.7)
				world.add_child(thing)
				_leftovers.append(thing)
				var from := TABLE + Vector3(0, 0.3, 0)
				var side := -1.0 if p == 0 else 1.0
				var to := Vector3(side * _random.randf_range(2.2, 4.9), Pizzeria.COUNTER, _random.randf_range(1.1, 3.1))
				var spin := Vector3(_random.randf_range(-1.4, 1.4), _random.randf_range(-3, 3), _random.randf_range(-1.4, 1.4))
				var t := create_tween()
				t.tween_method(func(k: float) -> void: thing.position = from.lerp(to, k) + Vector3.UP * sin(k * PI) * 1.8, 0.0, 1.0, 0.65)
				t.parallel().tween_property(thing, "rotation", spin, 0.65)


func _finish(view: Dictionary, first: bool) -> void:
	if first:
		_cover_up()
		for cover in _covers:
			cover.visible = false
		_set_common(Logic.shared(view.choices[0], view.choices[1]))
	_room.light_lamps(view.points)
	var good: bool = view.points >= view.need
	present({success = good}, "Dobrou chuť!" if good else "Nesní to ani holub")
	if not good:
		_common.char_it()
		_smoke = Look.smoke(0.8, 26, 2.2, Color(0.12, 0.1, 0.1, 0.5))
		_smoke.position = TABLE + Vector3(0, 0.3, 0)
		world.add_child(_smoke)
