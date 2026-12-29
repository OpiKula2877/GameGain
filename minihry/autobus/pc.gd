extends SceneScreen
## Noční linka 13 zevnitř. Dva se drží tyčí, sousedi sedí a důchodce to celé prospí.

const Logic := preload("res://minihry/autobus/logic.gd")
const SIZE := 1.5
const PLACE := 1.05
## Kam to s cestujícím hodí, x doprava a z k nám.
const THROWN := {"vlevo": Vector2(1, 0), "vpravo": Vector2(-1, 0), "brzda": Vector2(0, -1), "plyn": Vector2(0, 1)}
const SHOUTS := {"vlevo": "DOLEVA!", "vpravo": "DOPRAVA!", "brzda": "BRZDA!", "plyn": "PLYN!"}

var _view := {}
var _street: NightStreet
var _sign: BusSign
## Nohy cestujících zůstanou na místě, náklon dělá uzel pod nimi.
var _stands: Array[Node3D] = []
var _riders: Array[Node3D] = []
var _lie: Array[float] = [0.0, 0.0]
var _force := Vector2.ZERO
var _snore := 1.0
var _over := false


func _build() -> void:
	look(Vector3(0, 2.75, 7.9), Vector3(0, 1.75, -1.0))
	Look.add_night(world, 0.008)
	_street = NightStreet.new()
	world.add_child(_street)
	Look.add(world, "autobus_vnitrek")
	_sign = BusSign.new()
	_sign.position = Vector3(0, 3.04, -2.27)
	world.add_child(_sign)
	for p in 2:
		var stand := _stand(Vector3(-PLACE if p == 0 else PLACE, 0.0, 1.4))
		_stands.append(stand)
		actor(p, Vector3.ZERO, 0.0, SIZE, stand)
	var seats: Array[Vector3] = [Vector3(-2.2, 0, -1.2), Vector3(2.2, 0, -2.6), Vector3(-2.2, 0, 0.9), Vector3(2.2, 0, -0.9)]
	for at in seats:
		Look.add(world, "autobus_sedacka", at, 0.0, 0.92)
	var fans_at: Array[Vector3] = [seats[0], seats[1], seats[2]]
	crowd(fans_at, 0.0, 1.2)
	for f in fans:
		f.position += Vector3(0, 0.56, 0.05)
		_ride(f)
	var pan := _stand(seats[3] + Vector3(0, 0.45, 0.05))
	Look.add(pan, "stehovani_pan", Vector3.ZERO, -0.2, 1.15).rotation.z = 0.22
	_riders.append(pan)
	var driver := Look.add(world, "stehovani_pan", Vector3(-1.7, 0.55, -3.1), PI, 1.0)
	_riders.append(driver)
	lamp(Vector3(0, 3.1, 2.6), Color("ffe6b8"), 2.4, 6.0).light_specular = 0.0
	lamp(Vector3(0, 3.1, -1.4), Color("ffe6b8"), 1.6, 5.0).light_specular = 0.0


func _stand(at: Vector3) -> Node3D:
	var node := Node3D.new()
	node.position = at
	world.add_child(node)
	return node


## Přesune figurku na vlastní uzel, aby se kývala i s hopsáním.
func _ride(pawn: Pawn) -> void:
	var stand := _stand(pawn.position)
	pawn.reparent(stand)
	_riders.append(stand)


func _update(view: Dictionary) -> void:
	_view = view
	show_rounds(view)
	title("")
	var warn: bool = view.phase == "hra" and view.state == "varuje"
	var throw: bool = view.phase == "hra" and view.state == "hodi"
	_sign.show_sign(view.kind if warn or throw else "", 1.0 - view.t if warn else 0.0)
	note("Zatáčka: švihni do ní. Brzda: dolů. Plyn: nahoru." if view.phase == "pripravit" else "")
	if news("throw", [view.n, throw]) and throw:
		shake(0.6)
		pop(Vector3(0, 1.5, 0.4), SHOUTS[view.kind], BusSign.COLORS[view.kind], 0.36)
	for p in 2:
		if news("falls%d" % p, view.falls[p]):
			_fall(p, view)
		if news("holds%d" % p, view.holds[p]):
			pop(Vector3(-1.7 if p == 0 else 1.7, 2.1, 1.6), "DRŽÍ!", Ui.LEAF, 0.34)
	if view.phase in ["ukaz", "konec"] and not _over:
		_over = true
		_sign.show_sign("", 0.0)
		var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
		if winner >= 0:
			pawns[winner].rise()
			_lie[winner] = 0.0
			_lie[1 - winner] = 9.0
		present({winner = winner}, "" if winner >= 0 else "Remíza! Revizor bere oba.")


func _fall(p: int, view: Dictionary) -> void:
	var pawn := pawns[p]
	pawn.fall()
	_lie[p] = 0.95
	pop(Vector3(-1.7 if p == 0 else 1.7, 2.1, 1.6), ["ŽUCH!", "PRÁSK!", "AU!"][_random.randi() % 3], Ui.ROSE, 0.4)
	Look.burst(world, _stands[p].position + Vector3(0, 0.4, 0.2), [Color("fff1cf"), Color("ffb03a")] as Array[Color], 24, 3.2, 0.09)
	shake(0.8)
	var way: Vector2 = THROWN[view.kind]
	var home := Vector3(-PLACE if p == 0 else PLACE, 0, 1.4)
	var t := create_tween()
	t.tween_property(_stands[p], "position", home + Vector3(way.x * 0.55, 0, way.y * 0.9), 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_interval(0.7)
	t.tween_property(_stands[p], "position", home, 0.3)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	var throw: bool = _view.phase == "hra" and _view.state == "hodi"
	var kind: String = _view.kind
	var goal: Vector2 = THROWN[kind] if throw else Vector2.ZERO
	_force = _force.lerp(goal, 1.0 - exp(-delta * 9.0))
	var turn := 0.0
	if throw and kind in ["vlevo", "vpravo"]:
		turn = -1.0 if kind == "vlevo" else 1.0
	_street.drive(-turn, (1.5 if kind == "brzda" else (22.0 if kind == "plyn" else 9.0)) if throw else (0.0 if _over else 9.0), delta)
	var hum := sin(_age * 19.0) * 0.008
	for node in _riders:
		node.rotation.x = _force.y * 0.22
		node.rotation.z = -_force.x * 0.24 + hum
	for p in 2:
		var pawn := pawns[p]
		_stands[p].rotation = Vector3(_force.y * 0.3, 0, -_force.x * 0.36 + hum)
		if _lie[p] > 0.0:
			_lie[p] -= delta
			if _lie[p] <= 0.0:
				pawn.rise()
		if not _over and not pawn.down:
			pawn.reach("stranou" if throw else "vpred")
	_snore -= delta
	if _snore <= 0.0 and not _over:
		_snore = 1.8
		pop(Vector3(2.1, 2.3, -0.6), "Zzz", Ui.MUTED, 0.22)
