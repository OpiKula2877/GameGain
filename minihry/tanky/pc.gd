extends SceneScreen
## Tanková bitva na nočním pískovišti pod lampou. Kamera kouká skoro shora na celé bludiště.

const EYE := Vector3(0, 21.6, 10.4)
const AIM := Vector3(0, 0, -0.35)
const TRAIL := 9

var _field: TankField
var _tanks: Array[TankModel] = []
## Číslo střely -> {ball, tail: Array[MeshInstance3D], lamp}
var _shots := {}
var _view := {}
var _raised := false


func _build() -> void:
	look(EYE, AIM)
	Look.add_night(world, 0.0)
	_field = TankField.new()
	world.add_child(_field)
	spot(Vector3(-7, 24, 9), Vector3(0, 0, -0.5), Color("ffe3b8"), 10.0, 42.0)
	lamp(Vector3(17.5, 5.0, -6.0), Color("ff7fae"), 3.0, 14.0)
	lamp(Vector3(-17.5, 5.0, 3.0), Color("6f9dff"), 3.0, 14.0)
	for p in 2:
		var tank := TankModel.new(Ui.PLAYER[p])
		world.add_child(tank)
		tank.position = TankField.place(Vector2(0.5 if p == 0 else TankMaze.SIZE.x - 0.5, TankMaze.SIZE.y * 0.5))
		tank.seat(actor(p, Vector3(0, 0.06, 0), 0.0, 0.66, tank.turret()))
		_tanks.append(tank)
	crowd([Vector3(-9, 0.78, -7.7), Vector3(-3.2, 0.78, -7.7), Vector3(3.2, 0.78, -7.7), Vector3(9, 0.78, -7.7)], 0.0, 1.1)
	if game:
		_raise(game.view_for(Minigame.PC).walls)


func _update(view: Dictionary) -> void:
	_raise(view.walls)
	_view = view
	show_rounds(view)
	note(BounceColors.text(view.bounce) if view.phase == "hra" else "", BounceColors.of(view.bounce))
	if news("bounce", view.bounce) and view.bounce > 0:
		pop(Vector3(0, 2.0, 0), "ODRAZY %d×" % view.bounce, BounceColors.of(view.bounce), 1.5)
		shake(0.4)
	for p in 2:
		_follow(p, view)
	if news("sparks", view.sparks):
		Look.burst(world, TankField.place(view.spark_at, 0.5), [Color("ffd35e"), Color.WHITE] as Array[Color], 10, 2.4, 0.07, true, 0.4)
	_sync_shots(view.shots)
	if view.phase == "ukaz" or view.phase == "konec":
		_finale(view)


## Bludiště se staví jednou, většinou už pod pravidly.
func _raise(walls: Dictionary) -> void:
	if not _raised and not walls.is_empty():
		_raised = true
		_field.build(walls)


func _follow(p: int, view: Dictionary) -> void:
	var tank := _tanks[p]
	if news("fired%d" % p, view.fired[p]):
		tank.fire()
		Look.burst(world, tank.muzzle(), [Color("fff1cf"), Color("ffb03a"), Color("8a8290")] as Array[Color], 18, 2.6, 0.12, true, 0.4)
		shake(0.22)
	if view.down[p] and not tank.is_wreck():
		tank.position = TankField.place(view.hit_at[p])
		tank.explode()
		# Scéna postavená až po zásahu ukáže vrak, výbuch už ne.
		if _seen.has("hits%d" % p):
			_blast(p)
	elif not view.down[p] and tank.is_wreck():
		tank.back()
	news("hits%d" % p, view.hits[p])


func _blast(p: int) -> void:
	var at := _tanks[p].position + Vector3(0, 0.6, 0)
	pop(at + Vector3(0, 1.2, 0), ["BUM!", "PRÁSK!", "KŘACH!"][_random.randi() % 3], Ui.PLAYER[1 - p], 1.5)
	Look.burst(world, at, [Color("fff1cf"), Color("ffb03a"), Color("ff5a2a"), Color("3a3038")] as Array[Color], 90, 7.0, 0.2, true, 0.9)
	Look.burst(world, at, [Color("b8aecb"), Color("7d7396")] as Array[Color], 60, 5.0, 0.16, false, 1.2)
	shake(1.0)
	cheer(1.0)


func _finale(view: Dictionary) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if winner >= 0 and _outcome.is_empty():
		var at := TankField.place(view.pos[winner])
		travel(at + Vector3(0, 6.8, 5.4), at + Vector3(0, 0.2, -0.7), 1.3)
	present({winner = winner})


func _sync_shots(shots: Array) -> void:
	var alive := {}
	for s: Dictionary in shots:
		alive[s.id] = true
		if not _shots.has(s.id):
			_shots[s.id] = _new_shot(s)
		_draw_shot(_shots[s.id], s)
	for id: int in _shots.keys():
		if not alive.has(id):
			for node: Node in _shots[id].nodes:
				node.queue_free()
			_shots.erase(id)


func _new_shot(s: Dictionary) -> Dictionary:
	var at := TankField.place(s.pos, TankModel.GUN)
	var ball := Shapes.add(world, Shapes.ball(0.26), Color.WHITE, at, Vector3.ZERO, 3.2)
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := lamp(at, Color.WHITE, 3.0, 3.6)
	var nodes: Array[Node] = [ball, light]
	var tail: Array[MeshInstance3D] = []
	for i in TRAIL:
		# Ocas má barvu toho, kdo střílel.
		var dot := Shapes.add(world, Shapes.ball(0.2 * (1.0 - i / float(TRAIL + 1))), Ui.PLAYER[s.owner], at, Vector3.ZERO, 1.6)
		dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tail.append(dot)
		nodes.append(dot)
	return {ball = ball, light = light, tail = tail, nodes = nodes, path = [at], left = -1}


func _draw_shot(shot: Dictionary, s: Dictionary) -> void:
	var at := TankField.place(s.pos, TankModel.GUN)
	shot.ball.position = at
	shot.light.position = at + Vector3(0, 0.5, 0)
	if shot.left != s.left:
		shot.left = s.left
		var color := BounceColors.of(s.left)
		var material := shot.ball.material_override as StandardMaterial3D
		material.albedo_color = color
		material.emission = color
		shot.light.light_color = color
	var path: Array = shot.path
	if at.distance_to(path[0]) > 0.2:
		path.push_front(at)
		if path.size() > TRAIL:
			path.pop_back()
	for i in TRAIL:
		shot.tail[i].position = path[mini(i, path.size() - 1)]


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		_tanks[p].drive(_view.pos[p], _view.facing[p], _view.speed[p], _view.charge[p], BounceColors.of(_view.bounce), _view.safe[p], delta)
