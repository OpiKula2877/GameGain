extends SceneScreen
## Dvě skalní římsy nad fjordem, za vodou zasněžený břeh s milníky. Kladiva letí zleva doprava a kamera s nimi.

const Logic := preload("res://minihry/kladivo/logic.gd")
## Jeden metr ve scéně.
const METER := 0.42
## Kde za vodou začíná břeh, v metrech.
const SHORE := 12.0
const SIZE := 1.25
const LEDGES: Array[Vector3] = [Vector3(-1.2, 0.0, 1.7), Vector3(-1.2, 1.5, -1.6)]
const LANES: Array[float] = [1.7, -1.6]
const REACH := 1.0
const EYE := Vector3(1.6, 4.3, 12.2)
const AIM := Vector3(1.6, 2.7, 0)
## Kde kladivo odpočívá, dokud se netočí.
const RESTING := -2.6

var _spinning: Array[Node3D] = []
var _stuck: Array[Node3D] = []
var _goats: Array[Node3D] = []
var _goat_hop: Array[float] = []
var _flags: Array[Node3D] = []
var _view := {}
var _landed := -1
var _shown_angle: Array[float] = [0.0, 0.0]
var _eye_now := EYE
var _aim_now := AIM


func _build() -> void:
	look(EYE, AIM)
	world.add_child(ValhallaSky.new())
	for p in 2:
		_ledge(LEDGES[p])
		actor(p, LEDGES[p], 0.5, SIZE)
		var hammer := _hammer(p)
		_spinning.append(hammer)
		var flag := Look.add(world, "valhala_vlajka", Vector3.ZERO, 0.0, 0.55)
		Look.paint(flag, Ui.PLAYER[p], 0.2)
		flag.visible = false
		_flags.append(flag)
	_shore()
	crowd([Vector3(SHORE * METER + 1.0, 0, -4.2), Vector3(SHORE * METER + 9.0, 0, -4.4), Vector3(SHORE * METER + 18.0, 0, -4.2),
			Vector3(SHORE * METER + 28.0, 0, -4.4)] as Array[Vector3], -0.3, 1.2)
	title("")


func _hammer(p: int) -> Node3D:
	var node := Look.add(world, "kladivo_mjolnir")
	Look.paint(node, Ui.PLAYER[p], 0.3)
	return node


func _ledge(at: Vector3) -> void:
	_block(Rect2(at.x - 2.6, at.z - 1.2, 4.2, 2.4), at.y, "dlazba", Color("a3b3cc"))
	var torch := Look.shadowless(Look.add(world, "valhala_pochoden", at + Vector3(-2.1, 0, -0.7), 0.0, 0.85))
	torch.name = "Pochoden"
	lamp(at + Vector3(-2.0, 1.8, 0), Color("ff9440"), 2.2, 5.0)


func _block(area: Rect2, top: float, surface: String, tint: Color) -> void:
	var middle := area.get_center()
	var floor := Look.plate(world, surface, area.size, 0.36, tint)
	floor.position = Vector3(middle.x, top, middle.y)
	var height := top - ValhallaSky.WATER + 0.5
	var box := MeshInstance3D.new()
	box.mesh = Shapes.box(Vector3(area.size.x, height, area.size.y))
	box.material_override = Look.world_surface("skala", 0.3, Color("8fa2c4"))
	box.position = Vector3(middle.x, top - height / 2.0 - 0.02, middle.y)
	world.add_child(box)


func _shore() -> void:
	var from := SHORE * METER
	var far := Logic.LONGEST * METER * 1.3
	_block(Rect2(from, -5.6, far - from, 9.0), 0.0, "omitka", Color("dbe8f7"))
	for m in range(20, 121, 20):
		var post := Look.add(world, "kladivo_cedule", Vector3(m * METER, 0, -3.1), 0.0, 1.35)
		var label := text3d(post, Vector3(0, 1.32, 0.18), 0.36)
		label.font = load("res://ui/pisma/Bungee-Regular.ttf")
		label.text = str(m)
		# Čára přes celý břeh, ať je vidět, kdo ji přehodil.
		var line := Shapes.add(world, Shapes.box(Vector3(0.09, 0.02, 6.2)), Color("5f86b8"), Vector3(m * METER, 0.012, 0.1))
		line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for g: Array in [[27, 0.2, 0.5], [51, -0.4, -0.6], [74, 0.3, 0.2]]:
		var goat := Look.add(world, "kladivo_koza", Vector3(g[0] * METER, 0, g[1]), g[2], 0.85)
		_goats.append(goat)
		_goat_hop.append(0.0)
	for s: Array in [[9, -7.0, 1.3], [24, -7.6, 1.7], [38, -7.2, 1.5], [52, -7.6, 1.8]]:
		Look.add(world, "valhala_skala", Vector3(s[0], 0.4, s[1]), s[0], s[2])


# --- Stav ---

func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		hud.sign(_names, "Thorovo kladivo")
		_bring_back(view)
		for p in 2:
			_shown_angle[p] = view.angle[p] if view.turn[p] != 0 else RESTING
	title("%d. hod ze 3" % (view.throw + 1))
	countdown(view.ready_in if view.throw == 0 else 0.0, "TOČ!")
	clock(view.left if view.phase == "toc" else -1.0, view.total)
	for p in 2:
		corner(p, "nejdelší %s m" % _meters(view.best[p]))
		if news("gone%d" % p, view.gone[p]) and view.gone[p]:
			pawns[p].reach("vpred", 0.1)
			pawns[p].hop()
	note(_advice(view))
	if view.phase == "let" and view.flight >= 1.0 and _landed < view.throw:
		_landed = view.throw
		for p in 2:
			_land(p, view.throws[p][-1])
	if view.phase == "konec":
		_finale(view)


func _advice(view: Dictionary) -> String:
	return "Síla roste s otáčením. Pustit, když kladivo míří šikmo vzhůru k břehu." if view.phase == "toc" and view.throw == 0 else ""


static func _meters(value: float) -> String:
	return ("%.1f" % value).replace(".", ",")


## Scéna postavená uprostřed hry ukáže kladiva z dřívějších hodů.
func _bring_back(view: Dictionary) -> void:
	var done: int = view.throw if view.phase != "konec" else view.throw + 1
	_landed = done - 1
	for p in 2:
		for i in mini(done, view.throws[p].size()):
			_leave(p, view.throws[p][i])


func _spot(p: int, meters: float) -> Vector3:
	var x := maxf(meters * METER, LEDGES[p].x + 1.0)
	var y := 0.0
	if meters < SHORE:
		y = LEDGES[p].y if x < LEDGES[p].x + 1.6 else ValhallaSky.WATER
	return Vector3(x, y, LANES[p])


## Kladivo zůstane zabodnuté hlavou v zemi, z vody nekouká nic.
func _leave(p: int, meters: float) -> void:
	var at := _spot(p, meters)
	if at.y >= 0.0:
		var node := _hammer(p)
		node.position = at + Vector3(-0.35, 1.05, 0)
		node.rotation.z = PI + 0.45
		_stuck.append(node)
	if meters >= SHORE and meters >= _view.best[p]:
		_flags[p].visible = true
		_flags[p].position = at + Vector3(0.1, 0, -0.75)


func _land(p: int, meters: float) -> void:
	var at := _spot(p, meters)
	_leave(p, meters)
	_spinning[p].visible = false
	if at.y < -1.0:
		pop(Vector3(at.x, 0.4, at.z), "ŽBLUŇK!", Ui.MUTED, 0.8)
		Look.burst(world, at, [Color("e8fbff"), Color("8fe2ee")] as Array[Color], 90, 7.0, 0.14, false, 1.2)
		return
	if meters <= 0.0:
		pop(at + Vector3(0.2, 1.6, 0.4), "AU! NOHA!", Ui.ROSE, 0.6)
		pawns[p].fall()
		return
	pop(at + Vector3(0, 1.5 + 0.8 * p, 0.4), "%s m" % _meters(meters), Ui.PLAYER[p], 0.9)
	Look.burst(world, at + Vector3(0, 0.2, 0), [Color.WHITE, Color("bcd4ee")] as Array[Color], 90, 6.0, 0.15, false, 1.1)
	shake(0.7)
	cheer(1.0)
	for i in _goats.size():
		if absf(_goats[i].position.x - at.x) < 5.0:
			_goat_hop[i] = 1.0


func _finale(view: Dictionary) -> void:
	var winner: int = -1 if view.best[0] == view.best[1] else int(view.best[1] > view.best[0])
	for p in pawns:
		p.rise()
	present({winner = winner})


# --- Pohyb ---

func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		_swing(p, delta)
	for i in _goats.size():
		_goat_hop[i] = maxf(0.0, _goat_hop[i] - delta * 1.3)
		_goats[i].position.y = absf(sin(_goat_hop[i] * PI * 2.0)) * 0.8 * _goat_hop[i]
	_follow(delta)


func _hand(p: int) -> Vector3:
	return LEDGES[p] + Vector3(0.1, 1.45, 0.45)


func _swing(p: int, delta: float) -> void:
	var node := _spinning[p]
	var phase: String = _view.phase
	if phase == "konec" or (phase == "let" and _view.flight >= 1.0):
		node.visible = false
		return
	node.visible = true
	if _view.gone[p]:
		_fly(p, node, _view.flight)
		return
	if pawns[p].down:
		pawns[p].rise()
	pawns[p].reach("nahoru" if phase == "toc" else "vpred")
	_shown_angle[p] = Smooth.angle(_shown_angle[p], _view.angle[p] if _view.turn[p] != 0 else RESTING, 30.0, delta)
	node.position = _hand(p)
	node.rotation.z = _shown_angle[p] - PI / 2.0
	pawns[p].sway(-0.16 * cos(_shown_angle[p]) * _view.power[p])


## Dokud letí jen jeden, visí jeho kladivo těsně po odhodu nad vodou.
func _fly(p: int, node: Node3D, t: float) -> void:
	var from := _hand(p) + Vector3(cos(_view.rise[p]), sin(_view.rise[p]), 0) * 0.9
	var to := _spot(p, _view.throws[p][-1])
	var high := 0.8 + absf(to.x - from.x) * 0.24 * clampf(sin(_view.rise[p]) * 1.6, 0.2, 1.4)
	node.position = from.lerp(to, t) + Vector3(0, 4.0 * high * t * (1.0 - t), 0)
	if t <= 0.0:
		node.position.y += 0.06 * sin(_age * 9.0)
		node.rotation.z = _view.rise[p] - PI / 2.0
	else:
		node.rotation.z -= get_process_delta_time() * 17.0 * (1.0 - 0.3 * t)


## Při letu jede s nejrychlejším kladivem, po dopadu ukáže oba.
func _follow(delta: float) -> void:
	var eye := EYE
	var aim := AIM
	if _view.phase == "let":
		var a := _spinning[0].position if _view.flight < 1.0 else _spot(0, _view.throws[0][-1])
		var b := _spinning[1].position if _view.flight < 1.0 else _spot(1, _view.throws[1][-1])
		var middle := (a.x + b.x) / 2.0
		var gap := absf(a.x - b.x)
		var high := maxf(a.y, b.y)
		var back := maxf(10.0, maxf(gap * 0.85 + 5.0, 9.0 + high * 1.15))
		var y := maxf(1.6, high * 0.6 + 0.6)
		eye = Vector3(middle, y + 1.8 + back * 0.08, back + 1.7)
		aim = Vector3(middle, y, 0)
	elif _view.phase == "konec":
		var best: int = int(_view.best[1] > _view.best[0])
		eye = Vector3(LEDGES[best].x + 0.4, LEDGES[best].y + 2.6, LEDGES[best].z + 6.4)
		aim = Vector3(LEDGES[best].x + 0.4, LEDGES[best].y + 1.5, LEDGES[best].z)
	var speed := 9.0 if _view.phase == "let" else 3.5
	_eye_now = Smooth.vec(_eye_now, eye, speed, delta)
	_aim_now = Smooth.vec(_aim_now, aim, speed, delta)
	look(_eye_now, _aim_now)
