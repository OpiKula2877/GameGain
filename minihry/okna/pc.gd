extends SceneScreen
## Fasáda paneláku ve dvě ráno. Hráči visí na lávkách po stranách a do oken házejí balonky s barvou.

const Logic := preload("res://minihry/okna/logic.gd")

const EYE := Vector3(0, 4.3, 15.3)
const AIM := Vector3(0, 4.95, 0)
const COLUMN := 2.1
const FLOOR := 1.45
const LIFT_X := 6.95
const LIFT_Z := 1.45
const LIFT_SIZE := 1.42
## Výška lávky na konci, vítěz je pak pod velkým nápisem.
const PODIUM := 2.1
const ANGRY: Array[String] = ["CO JE?!", "TICHO!", "POLICIE!", "SPÍM!"]

var _panes: Array[OknaPane] = []
var _lifts: Array[Node3D] = []
var _height: Array[float] = [1.4, 1.4]
var _view := {}
var _filming := false


func _build() -> void:
	look(EYE, AIM)
	_night()
	_house()
	for i in Logic.COUNT:
		var pane := OknaPane.new()
		pane.position = _place(i)
		world.add_child(pane)
		_panes.append(pane)
	for p in 2:
		_lifts.append(_lift(p))
	hud.sign(_names, "Okna")


## Studená noc, aby bylo jediné teplé světlo to v oknech.
func _night() -> void:
	Look.add_night(world, 0.0)
	for node in world.get_children():
		if node is WorldEnvironment:
			node.environment.ambient_light_color = Color("8fa8dc")
			node.environment.ambient_light_energy = 0.82
		elif node is DirectionalLight3D and node.shadow_enabled:
			node.light_color = Color("a8ccff")
			node.light_energy = 1.1
	for side: float in [-1.0, 1.0]:
		spot(Vector3(side * 4.0, 7.5, 9.5), Vector3(side * LIFT_X, 2.8, 1.0), Color("fff1d6"), 3.2, 24.0, false)


func _house() -> void:
	Look.add(world, "okna_fasada")
	for side: float in [-1.0, 1.0]:
		Look.add(world, "okna_bok", Vector3(side * 7.35, 0, -0.25))
		Look.add(world, "okna_bok", Vector3(side * 13.65, 0, -0.25))
	var ground := Look.plate(world, "trava", Vector2(60, 14), 0.5, Color(0.36, 0.60, 0.72))
	ground.position = Vector3(0, -0.62, 6.0)
	for i in 13:
		Look.add(world, "ker", Vector3(-9.0 + i * 1.5, -0.75, 1.1 + 0.25 * (i % 3)), i * 1.9, 1.0 + 0.15 * (i % 2))
	for spec: Array in [["lavicka", -2.2, 3.4, 0.2, 1.1], ["kocka", -1.9, 3.6, 0.4, 0.0], ["popelnice", 3.0, 3.0, -0.3, 1.0]]:
		if spec[4] > 0.0:
			Look.add(world, spec[0], Vector3(spec[1], -0.62, spec[2]), spec[3], spec[4])
	# Sousedi, kteří to z lodžií sledují už od začátku.
	var places: Array[Vector3] = []
	for spec: Array in [[-7.9, 0], [6.9, 5], [-7.9, 4], [6.9, 1]]:
		places.append(Vector3(spec[0], spec[1] * FLOOR + 0.36, -0.72))
	crowd(places, 0.0, 0.86)


func _place(i: int) -> Vector3:
	return Vector3((i % Logic.COLUMNS - 1.5) * COLUMN, (Logic.ROWS - 0.5 - i / Logic.COLUMNS) * FLOOR, 0)


func _lift(p: int) -> Node3D:
	var side := -1.0 if p == 0 else 1.0
	var lift := Node3D.new()
	lift.position = Vector3(side * LIFT_X, _height[p], LIFT_Z)
	world.add_child(lift)
	Look.paint(Look.add(lift, "okna_lavka", Vector3.ZERO, 0.0, LIFT_SIZE), Ui.PLAYER[p], 0.3)
	for k: float in [-1.0, 1.0]:
		var rope := Shapes.add(lift, Shapes.cone(0.025, 0.025, 14.0), Color("b9bfd0"), Vector3(k * 1.08 * LIFT_SIZE, 8.6, 0.45 * -LIFT_SIZE))
		rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pawn := actor(p, Vector3.ZERO, -side * 0.75, 1.5, lift)
	pawn.ring.visible = false
	return lift


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	countdown(view.ready_in, "KLEPEJ!")
	clock(-1.0 if view.over or view.ready_in > 0.0 else view.left, Logic.SECONDS)
	note("Disko je za 3. Soused s pánví bod bere." if view.ready_in > 0.0 or view.left > Logic.SECONDS - 3.0 else "", Ui.GOLD)
	for p in 2:
		score(p, view.scores[p])
	for i in view.windows.size():
		var w: Dictionary = view.windows[i]
		var was: String = _panes[i].kind
		var taken: bool = not first and w.owner >= 0 and _panes[i].painter != w.owner
		if taken:
			_throw(w.owner, i, was)
		elif was == "soused" and w.kind == "":
			_scold(view, i)
		_panes[i].show_window(w, taken)
	for p in 2:
		news("scolds%d" % p, view.scolds[p])
	_view = view
	if view.over:
		_finish(first)


## Balonek s barvou letí z lávky do okna.
func _throw(p: int, i: int, kind: String) -> void:
	var to := _panes[i].position + Vector3(0, 0, 0.1)
	_height[p] = clampf(to.y - 1.6, 0.3, 4.6)
	var from := _lifts[p].position + Vector3(0, 2.0, 0.3)
	var ball := Shapes.add(world, Shapes.ball(0.2), Ui.PLAYER[p], from, Vector3.ZERO, 0.5)
	var t := create_tween()
	t.tween_method(func(k: float) -> void: ball.position = from.lerp(to, k) + Vector3(0, 2.4 * k * (1.0 - k), 0.8 * sin(k * PI)), 0.0, 1.0, 0.13)
	t.tween_callback(func() -> void:
		ball.queue_free()
		var points: int = Logic.POINTS.get(kind, 1)
		Look.burst(world, to, [Ui.PLAYER[p], (Ui.PLAYER[p] as Color).lightened(0.4)] as Array[Color], 26 if points == 1 else 70, 3.4, 0.11, false, 0.8)
		if points > 1:
			pop(to + Vector3(0, 0.2, 0.6), "+%d" % points, Ui.GOLD, 0.9)
			shake(0.4)
			cheer(1.2))
	pawns[p].reach("vpred", 0.06)
	pawns[p].squash(0.35)


## Soused, na kterého někdo klepl, po něm hodí botu. Když jen zavřel okno sám, nic se neděje.
func _scold(view: Dictionary, i: int) -> void:
	for p in 2:
		if not _seen.has("scolds%d" % p) or view.scolds[p] <= _seen["scolds%d" % p]:
			continue
		var from := _panes[i].position + Vector3(0, 0.1, 0.4)
		pop(from + Vector3(0, 0.3, 0.6), ANGRY[_random.randi() % ANGRY.size()], Color("ff6a5a"), 0.75)
		var boot := Look.add(world, "petardy_bota", from, 0.0, 1.5)
		var t := create_tween()
		t.tween_method(func(k: float) -> void:
			boot.position = from.lerp(_lifts[p].position + Vector3(0, 1.7, 0.3), k) + Vector3(0, 4.0 * k * (1.0 - k), k)
			boot.rotation = Vector3(k * 9.0, k * 4.0, 0), 0.0, 1.0, 0.38)
		t.tween_callback(func() -> void:
			boot.queue_free()
			pawns[p].squash()
			pop(_lifts[p].position + Vector3(0, 2.2, 0.6), "−1", Color("ff6a5a"), 0.8)
			shake(0.45))


func _finish(at_once: bool) -> void:
	var winner := -1 if _view.scores[0] == _view.scores[1] else int(_view.scores[1] > _view.scores[0])
	if not _filming:
		_filming = true
		_height = [PODIUM, PODIUM]
		if winner >= 0:
			var side := -1.0 if winner == 0 else 1.0
			travel(Vector3(side * 4.4, 4.0, 11.2), Vector3(side * 4.4, 4.2, 0), 0.01 if at_once else 1.1)
	present({winner = winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		var lift := _lifts[p]
		var before := lift.position.y
		lift.position.y = Smooth.num(before, _height[p], 3.2, delta)
		lift.rotation.z = 0.025 * sin(_age * 1.7 + p * 2.0) + clampf((lift.position.y - before) * 0.4, -0.05, 0.05)
		var side := -1.0 if p == 0 else 1.0
		pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, 0.0 if _view.over else -side * 0.75, 6.0, delta)
