extends SceneScreen
## Sídliště z ptačí perspektivy. Jezdci na holubech dělají z ulice galerii moderního umění.

const Logic := preload("res://minihry/nalet/logic.gd")
const KERB := 0.11
const CAR_COLORS: Array[Color] = [Color("e8b93a"), Color("4f9a5b"), Color("d9e0e6"), Color("a34a3c"), Color("7d5bb5"), Color("e87a9a")]
const COATS: Array[Color] = [Color("c9a15a"), Color("6f8f4e"), Color("b5574a"), Color("8a6bb0"), Color("d8c7a4"), Color("5b6f9c")]
## Kam na modelu dopadne cákanec: místo, velikost.
const ROOF := {auto = [Vector3(0, 0.93, 0.18), 0.72], kabriolet = [Vector3(0, 0.62, 0.92), 0.8]}
const MOST_STAINS := 40
const STORE := Vector3(0, -5, 0)

var _view := {}
var _birds: Array[NaletBird] = []
## id cíle -> {node, body, kind, dirty, step}
var _things := {}
## id nákladu -> uzel
var _falling := {}
var _splashed := {}
var _stains: Array[Node3D] = []
var _convertible: Node3D
var _finish := false


func _build() -> void:
	look(Vector3(0, 17.0, 8.2), Vector3(0, 0, -0.75))
	Look.add_evening(world, 0.002)
	NaletStreet.build(world)
	for p in 2:
		var rider := actor(p, Vector3.ZERO, 0.0, 0.92)
		world.remove_child(rider)
		var bird := NaletBird.new(p, rider)
		world.add_child(bird)
		_birds.append(bird)
		bird.fly(Logic.START * Vector2(-1 if p == 0 else 1, 1), Vector2.ZERO, Logic.LOAD, 0.0)


	_warm_up()


## Všechno, co se objeví až za hry, se vykreslí hned na začátku schované pod trávníkem.
## Jinak by první kabriolet nebo cákanec obraz zadrhl.
func _warm_up() -> void:
	_convertible = Look.add(world, "nalet_kabriolet", STORE, 0.0, 1.15)
	_seat_crew(_convertible)
	for thing in ["nalet_chodec", "nalet_pani", "nalet_fleka", "nalet_naklad", "auto", "pradlo"]:
		Look.add(world, thing, STORE)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	title("Nálet", Ui.CREAM)
	for t: Dictionary in view.targets:
		_show_target(t)
	_forget(_things, view.targets)
	for d: Dictionary in view.drops:
		_show_drop(d)
	_forget(_falling, view.drops)
	for s: Dictionary in view.splats:
		_splash(s)
	if news("bumps", view.bumps):
		_crash(view)
	_say(view)
	_view = view
	if view.phase == "ukaz" or view.phase == "konec":
		_end(view)


func _say(view: Dictionary) -> void:
	if view.phase != "hra":
		note("")
	elif view.targets.any(func(t: Dictionary) -> bool: return t.kind == "kabriolet" and t.dirty < 0):
		note("Kabriolet! Je za pět a nemá střechu.", Color("ff7db8"))
	elif view.left < Logic.RUSH:
		note("Dopravní špička!", Ui.GOLD)
	else:
		note("")


func _forget(shown: Dictionary, list: Array) -> void:
	var here := {}
	for x: Dictionary in list:
		here[x.id] = true
	for id: int in shown.keys():
		if not here.has(id):
			var thing: Variant = shown[id]
			if thing is Dictionary and thing.kind == "kabriolet":
				thing.body.reparent(world, false)
				thing.body.position = STORE
			(thing.node if thing is Dictionary else thing).queue_free()
			shown.erase(id)


# --- Cíle ---

func _show_target(t: Dictionary) -> void:
	if not _things.has(t.id):
		_things[t.id] = _new_target(t)
	var thing: Dictionary = _things[t.id]
	thing.node.position.x = t.at.x
	thing.node.position.z = t.at.y
	if thing.dirty == t.dirty:
		return
	thing.dirty = t.dirty
	if t.dirty >= 0:
		_soil(thing, t.dirty)
	else:
		thing.stain.queue_free()
		Look.burst(world, thing.node.position + Vector3(0, 1.4, 0.4), [Color.WHITE, Color("bfe9ff")] as Array[Color], 18, 2.0, 0.1, true, 0.7)


func _new_target(t: Dictionary) -> Dictionary:
	var node := Node3D.new()
	node.position = Vector3(t.at.x, KERB if t.kind == "chodec" else 0.0, t.at.y)
	world.add_child(node)
	var body: Node3D
	match t.kind:
		"auto":
			body = Look.add(node, "auto", Vector3.ZERO, 0.0, 1.16)
			Look.tint(body, "lak_auto", CAR_COLORS[_mix(t.id, CAR_COLORS.size())])
		"kabriolet":
			body = _convertible
			body.reparent(node, false)
			body.position = Vector3.ZERO
		"chodec":
			body = Look.add(node, ["nalet_chodec", "nalet_pani"][_mix(t.id + 50, 2)], Vector3.ZERO, 0.0, 1.3)
			Look.paint(body, COATS[_mix(t.id, COATS.size())])
		_:
			body = Look.add(node, "pradlo", Vector3.ZERO, 0.0, 1.2)
			node.rotation.x = -_lean(t.at.y)
	if t.move.x != 0.0:
		node.rotation.y = PI / 2.0 if t.move.x > 0.0 else -PI / 2.0
	return {node = node, body = body, kind = t.kind, dirty = -1, step = t.id * 0.7, stain = null, wobble = 0.0}


## Prádlo u spodního okraje je vidět skoro shora, tak se šňůra zakloní ke kameře.
func _lean(y: float) -> float:
	return 0.55 if y > 0.0 else 0.15


## Pestrý výběr, který po výpadku vyjde stejně.
func _mix(id: int, count: int) -> int:
	return int(fposmod(sin(id * 12.99) * 437.58, 1.0) * count)


func _seat_crew(car: Node3D) -> void:
	var ids := spectators()
	for i in 2:
		var p := Pawn.new(ids[i], i)
		p.ring.visible = false
		p.position = Vector3(0.24 if i == 0 else -0.24, 0.4, -0.02)
		p.scale = Vector3.ONE * 0.62
		car.add_child(p)
		fans.append(p)


func _soil(thing: Dictionary, player: int) -> void:
	var stain := Look.model("nalet_fleka")
	Look.paint(stain, Ui.PLAYER[player])
	thing.stain = stain
	thing.wobble = 0.0 if _view.is_empty() else 1.0
	thing.body.add_child(stain)
	match thing.kind:
		"chodec":
			stain.position = Vector3(0, 1.21 if thing.node.get_child(0).get_meta("decor") == "nalet_chodec" else 1.1, 0)
			stain.scale = Vector3.ONE * 0.42
		"pradlo":
			stain.position = Vector3(-0.35, 1.0, 0.34)
			stain.rotation.x = PI / 2.0
			stain.scale = Vector3.ONE * 0.8
		_:
			stain.position = ROOF[thing.kind][0]
			stain.scale = Vector3.ONE * ROOF[thing.kind][1]


# --- Náklad ---

func _show_drop(d: Dictionary) -> void:
	if not _falling.has(d.id):
		var node := Look.model("nalet_naklad")
		Look.paint(node, Ui.PLAYER[d.owner])
		world.add_child(node)
		_falling[d.id] = node
		_birds[d.owner].jolt(0.35)
		_birds[d.owner].pawn.squash(0.3)
	var at: Vector2 = d.from.lerp(d.to, d.t)
	var falling: Node3D = _falling[d.id]
	falling.position = Vector3(at.x, lerpf(NaletBird.FLY - 0.5, 0.2, d.t * d.t), at.y)
	falling.scale = Vector3.ONE * lerpf(0.6, 1.15, d.t)


func _splash(s: Dictionary) -> void:
	if _splashed.has(s.id):
		return
	_splashed[s.id] = true
	var at := Vector3(s.at.x, 0.05, s.at.y)
	var colors: Array[Color] = [Color.WHITE, Color("f4f1dc"), Ui.PLAYER[s.owner]]
	if s.points == 0:
		if _view.is_empty():
			return
		Look.burst(world, at, colors, 14, 2.6, 0.1, false, 0.6)
		_leave_stain(at, s.owner)
		return
	if _view.is_empty():
		return
	at.y = 1.3
	Look.burst(world, at, colors, 24 + 14 * s.points, 3.0 + s.points * 0.5, 0.13, false, 1.0)
	pop(at + Vector3(0, 0.8, 0), "+%d" % s.points, Ui.PLAYER[s.owner], 0.75 + 0.17 * s.points)
	if s.points >= 3:
		_birds[s.owner].pawn.hop()
	if s.points >= 5:
		shake(0.7)
		cheer(1.5)


func _leave_stain(at: Vector3, player: int) -> void:
	var stain := Look.add(world, "nalet_fleka", at, _random.randf() * TAU, 0.75)
	if absf(at.z) > 2.6 and absf(at.z) < 4.5:
		stain.position.y = KERB + 0.03
	Look.paint(stain, Ui.PLAYER[player])
	_stains.append(stain)
	if _stains.size() > MOST_STAINS:
		_stains.pop_front().queue_free()


func _crash(view: Dictionary) -> void:
	var middle: Vector2 = (view.birds[0] + view.birds[1]) / 2.0
	var at := Vector3(middle.x, NaletBird.FLY + 0.6, middle.y)
	Look.burst(world, at, [Color("8f9dc4"), Color.WHITE, Color("2c2c40")] as Array[Color], 34, 4.2, 0.17, false, 1.4)
	pop(at + Vector3(0, 0.5, 0), ["VRKÚ!", "KŘÁP!", "PEŘÍ!"][_random.randi() % 3], Ui.CREAM, 0.7)
	shake(0.4)
	for b in _birds:
		b.jolt(-0.5)
		b.pawn.squash(0.6)


# --- Konec ---

func _end(view: Dictionary) -> void:
	if _finish:
		return
	_finish = true
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	present({winner = winner})
	for p in 2:
		_birds[p].aim.visible = false
		if winner == 1 - p:
			var stain := _birds[p].pawn.wear("nalet_fleka", 0.75)
			Look.paint(stain, Ui.PLAYER[winner])


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		var at: Vector2 = _view.birds[p]
		var speed: Vector2 = _view.speed[p]
		if _finish:
			# Na vyhlášení slétnou pod nápis, aby byl vítěz vidět.
			var now := Vector2(_birds[p].position.x, _birds[p].position.z)
			var home := Vector2(-3.6 if p == 0 else 3.6, 3.9)
			at = now.lerp(home, 1.0 - exp(-delta * 3.0))
			speed = (at - now) / maxf(delta, 0.001) if now.distance_to(home) > 0.3 else Vector2(0, 0.7)
		_birds[p].fly(at, speed, _view.load[p], delta)
	for thing: Dictionary in _things.values():
		_animate(thing, delta)


func _animate(thing: Dictionary, delta: float) -> void:
	var body: Node3D = thing.body
	thing.wobble = maxf(0.0, thing.wobble - delta * 1.4)
	var shaken: float = sin(thing.wobble * 26.0) * thing.wobble
	match thing.kind:
		"chodec":
			var moving: bool = _view.phase == "hra" or _view.phase == "pripravit"
			thing.step += delta * (13.0 if thing.dirty >= 0 else 8.0) * float(moving)
			body.rotation.z = sin(thing.step) * 0.13 + shaken * 0.2
			body.position.y = absf(cos(thing.step)) * 0.07 + thing.wobble * absf(sin(thing.wobble * 9.0)) * 0.5
		"pradlo":
			body.rotation.x = sin(_age * 1.6 + body.global_position.x) * 0.05 + shaken * 0.25
		_:
			body.rotation.z = shaken * 0.16
			body.position.y = absf(sin(_age * 11.0 + body.global_position.z)) * 0.015
