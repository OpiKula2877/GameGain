extends SceneScreen
## Noční rozvoz starým městem. Kamera jede za skútrem po ose ulice, takže nikdy nevletí do domu.

const BEHIND := 6.0
const HEIGHT := 4.1
const AHEAD := 4.2
const RIDER := 1.2
const STANDING := 1.25
const CAUSES := {"klouzla": "KLOUZLA!", "zed": "BUM!", "auto": "PRÁSK!", "vymol": "DRNC!", "opilec": "MOJE PIVO!"}
const ENDS := {"dovezeno": "Dovezeno!", "prazdno": "Prázdná krabice", "pozde": "Pozdě!"}

var _view := {}
var _city: RozvozCity
var _ride: RozvozRide
var _walkers: Array[Node3D] = []
var _customers: Array[Pawn] = []
var _along := 0.0
var _eye_side := 0.0
var _parked := false
var _fov := 52.0


func _build() -> void:
	Look.add_night(world, 0.009)
	camera.fov = _fov
	_ride = RozvozRide.new()
	world.add_child(_ride)
	for p in 2:
		var rider := actor(p, Vector3.ZERO, 0.0, RIDER, _ride)
		rider.ring.visible = false


## Město se staví podle trasy z prvního pohledu.
func _build_city(view: Dictionary) -> void:
	_city = RozvozCity.new(view.route, view.cars, view.holes)
	world.add_child(_city)
	for w: Dictionary in view.walkers:
		_walkers.append(Look.add(world, "rozvoz_opilec", _city.place(w.s, w.side), 0.0, 1.35))
	var ids := spectators()
	for i in 2:
		var at: float = [view.route.half, view.route.length][i] + 6.5
		var fan := Pawn.new(ids[i], i)
		fan.ring.visible = false
		fan.scale = Vector3.ONE * 1.25
		fan.position = _city.place(at, -3.5, 0.0)
		fan.rotation.y = _city.forward(at) + PI
		world.add_child(fan)
		_customers.append(fan)
	_ride.board(pawns, view.driver)
	_ride.show_slices(view.slices)
	_along = view.along
	_eye_side = view.side


func _update(view: Dictionary) -> void:
	if _city == null:
		_build_city(view)
	title("Rozvoz", Ui.CREAM)
	clock(view.left if view.phase != "konec" else -1.0, view.total)
	countdown(view.ready_in, "ŠLAP!")
	for p in 2:
		corner(p, "Řídítka a klakson" if p == view.driver else "Plyn a brzda")
	_city.gates[0].text = "ŠPATNĚ!" if view.second else "ADRESA"
	_city.gates[1].text = "ADRESA"
	if news("phase", view.phase):
		if view.phase == "stridani":
			_swap(view)
		elif view.phase == "konec":
			verdict("")
		elif view.phase == "jizda" and view.second:
			verdict("ŠLAP!", Ui.LEAF)
			get_tree().create_timer(0.8).timeout.connect(func() -> void:
				if _view.phase == "jizda":
					verdict(""))
	elif view.phase == "stridani" and _verdict_free():
		verdict("STŘÍDÁNÍ!", Ui.GOLD)
	if news("lost", view.lost):
		_lose(view)
	if news("crashes", view.crashes):
		shake(0.8)
		_ride.shake_up()
		_dust(view)
	if news("horns", view.horns):
		_honk()
	_say(view)
	_view = view
	if view.phase == "konec":
		_finish(view)


func _verdict_free() -> bool:
	return not hud._band.visible


func _say(view: Dictionary) -> void:
	var worst: bool = view.slices <= 2
	match view.phase:
		"stridani":
			note("Tady to není. %s teď řídí, %s má plyn a brzdu." % [_names[view.driver], _names[1 - view.driver]], Ui.GOLD)
		"konec":
			note({"dovezeno": "V krabici zbylo dílků: %d" % view.slices, "prazdno": "Pizza je po celém městě.", "pozde": "Pizza je studená a zákazník taky."}[view.why])
		_:
			if view.slip > 0.4:
				note("Pizza ujíždí!", Ui.ROSE)
			elif view.phase == "jizda" and view.left < 12.0:
				note("Pizza chladne!", Ui.GOLD)
			else:
				note("Dílků v krabici: %d" % view.slices, Ui.ROSE if worst else Ui.CREAM)


func _swap(view: Dictionary) -> void:
	verdict("STŘÍDÁNÍ!", Ui.GOLD)
	_ride.swap(view.driver)
	_customers[0].hop()
	_customers[0].reach("stranou")
	# Až přijede kamera, jinak by to zakryl velký nápis.
	get_tree().create_timer(0.9).timeout.connect(func() -> void:
		pop(_customers[0].position + Vector3(0, 1.5, 0), "TADY NE!", Ui.ROSE, 0.42))


func _lose(view: Dictionary) -> void:
	var way: float = view.slide_way if view.cause == "klouzla" else (1.0 if view.lost % 2 == 0 else -1.0)
	_ride.throw_slice(view.slices, world, -way)
	_ride.show_slices(view.slices)
	var at := _ride.tray.global_position
	pop(at + Vector3(0, 1.3, 0), CAUSES.get(view.cause, "AU!"), Ui.ROSE, 0.55)
	Look.burst(world, at, [Color("ffc93f"), Color("d8392f"), Color("7fbf3a")] as Array[Color], 30, 3.6, 0.1, false, 0.9)


func _dust(view: Dictionary) -> void:
	var front := _ride.position + _ride.basis.z * 1.1 + Vector3(0, 0.5, 0)
	var glow: bool = view.cause in ["auto", "zed"]
	Look.burst(world, front, [Color("ffe08a"), Color("ff9a4a"), Color.WHITE] as Array[Color], 36, 4.6, 0.09, glow, 0.7)


func _honk() -> void:
	pop(_ride.position + _ride.basis.z * 1.6 + Vector3(0, 2.0, 0), "TÚÚÚT!", Ui.LEAF, 0.45)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.8
	ring.outer_radius = 0.95
	var wave := Shapes.add(world, ring, Color(0.7, 1.0, 0.5, 0.8), _ride.position + _ride.basis.z * 1.8 + Vector3(0, 0.8, 0), Vector3.ZERO, 1.6)
	var paint: StandardMaterial3D = wave.material_override
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wave.scale = Vector3(1, 0.3, 1)
	var t := wave.create_tween().set_parallel()
	t.tween_property(wave, "scale", Vector3(6, 0.3, 6), 0.5)
	t.tween_property(wave, "position", wave.position + _ride.basis.z * 5.0, 0.5)
	t.tween_property(paint, "albedo_color:a", 0.0, 0.5)
	t.chain().tween_callback(wave.queue_free)


## Posádka slezla a stojí na ulici před skútrem, kamera ji objede zepředu.
func _finish(view: Dictionary) -> void:
	if _outcome.is_empty() and not _parked:
		_parked = true
		var t := create_tween()
		t.tween_method(_circle.bind(view.stop + 1.6, _eye_from, _eye_to), 0.0, 1.0, 1.3).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if view.speed > 0.1 or not _outcome.is_empty():
		return
	for p in 2:
		var one := pawns[p]
		one.get_node("Praporek").visible = false
		one.reparent(world)
		one.rotation = Vector3(0, _city.forward(view.along), 0)
		one.scale = Vector3.ONE * STANDING
		one.position = _city.place(view.along + 2.1, 1.5 if p == view.driver else -1.5)
		one.ring.visible = true
	_ride.leave()
	if view.why == "dovezeno":
		_customers[1].reach("nahoru")
		_customers[1].celebrate()
	present({success = view.why == "dovezeno"}, ENDS[view.why])


## Kamera objede skútr bokem ulice zezadu dopředu.
func _circle(k: float, along: float, from: Vector3, to: Vector3) -> void:
	var turn := _city.forward(along)
	var ahead := Vector3(sin(turn), 0, cos(turn))
	var beside := Vector3(ahead.z, 0, -ahead.x)
	var middle := _city.place(along)
	var orbit := middle - ahead * cos(k * PI) * 7.2 + beside * sin(k * PI) * 3.6 + Vector3(0, 2.9, 0)
	var join := smoothstep(0.0, 0.35, k)
	look(from.lerp(orbit, join), to.lerp(middle + Vector3(0, 1.95, 0), join))


func _process(delta: float) -> void:
	if not _view.is_empty():
		_move(delta)
	super(delta)


func _move(delta: float) -> void:
	var at: Vector2 = _view.pos
	_ride.position = Smooth.vec(_ride.position, Vector3(at.x, 0, at.y), 30.0, delta) if _ride.position.distance_to(Vector3(at.x, 0, at.y)) < 3.0 \
			else Vector3(at.x, 0, at.y)
	_ride.rotation.y = lerp_angle(_ride.rotation.y, PI - _view.angle, 1.0 - exp(-delta * 22.0))
	_ride.drive(_view, delta)
	_move_walkers(delta)
	if _parked:
		camera.fov = Smooth.num(camera.fov, 42.0, 4.0, delta)
		return
	_along = Smooth.num(_along, _view.along, 12.0, delta) if absf(_along - _view.along) < 8.0 else _view.along
	_eye_side = Smooth.num(_eye_side, _view.side, 4.0, delta)
	look(_city.place(_along - BEHIND, _eye_side * 0.55, HEIGHT), _city.place(_along + AHEAD, _eye_side * 0.7, 0.9))
	_fov = Smooth.num(_fov, 50.0 + 0.8 * _view.speed, 3.0, delta)
	camera.fov = _fov


func _move_walkers(delta: float) -> void:
	for i in _walkers.size():
		var w: Dictionary = _view.walkers[i]
		var node := _walkers[i]
		var curb := RozvozCity.CURB * smoothstep(RozvozRoute.ROAD - 0.1, RozvozRoute.ROAD + 0.2, absf(w.side))
		if w.down:
			var away := _city.place(w.s + 0.8, w.side + 1.1 * w.way, 0.28)
			node.position = Smooth.vec(node.position, away, 7.0, delta)
			node.rotation.z = Smooth.num(node.rotation.z, 1.5, 9.0, delta)
			continue
		node.position = _city.place(w.s, w.side, curb + (0.1 * absf(sin(_age * 16.0)) if w.scared > 0.0 else 0.0))
		var turn := _city.forward(w.s) - signf(w.way) * PI / 2.0
		if w.pause > 0.0 or (w.scared > 0.0 and absf(w.side) >= RozvozStreet.CURB):
			turn = _city.forward(w.s) + PI
		node.rotation.y = Smooth.angle(node.rotation.y, turn, 8.0, delta)
		node.rotation.z = 0.13 * sin(_age * (4.0 if w.scared <= 0.0 else 17.0) + i)
