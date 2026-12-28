extends SceneScreen
## Zasněžený dvůr. Celý je pořád vidět, u každého hodu svítí místo dopadu.

const Logic := preload("res://minihry/koulovacka/logic.gd")
const EYE := Vector3(0, 12.3, 9.4)
const AIM := Vector3(0, 0, -0.75)
## Kam si hráči stoupnou na vyhlášení, pod nápis a mimo barikády.
const STAGE := Vector2(1.7, 2.3)
const STATES: Array[String] = ["", "koulovacka_blok_2", "koulovacka_blok"]

var _view := {}
var _throwers: Array[KoulovackaThrower] = []
var _marks: Array[KoulovackaMark] = []
var _spots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
## Díly barikád: {full, broken, rest} a poslední známý stav.
var _walls: Array[Dictionary] = []
var _piles: Array[Node3D] = []
## Číslo koule -> {node, mark}
var _balls := {}
var _avalanche := false


func _build() -> void:
	look(EYE, AIM)
	KoulovackaPlace.build(self)
	for i in KoulovackaYard.BLOCKS.size():
		var at := _at(KoulovackaYard.BLOCKS[i])
		var turn := PI if i % 2 == 0 else 0.0
		_walls.append({nodes = [Look.add(world, "koulovacka_zbytek", at, i * 1.3), Look.add(world, STATES[1], at, turn), Look.add(world, STATES[2], at, turn)], hp = -1})
	for i in KoulovackaYard.PILES.size():
		var at := _at(KoulovackaYard.PILES[i])
		_piles.append(Look.add(world, "koulovacka_hromada", at, i * 0.8, 1.0))
		if absf(at.x) > 3.0:
			Look.add(world, "koulovacka_lopata", at + Vector3(signf(at.x) * 0.5, 0, -0.25), 0.5 * signf(at.x)).rotation.z = 0.22 * signf(at.x)
	for p in 2:
		var figure := actor(p, Vector3.ZERO, 0.0, KoulovackaThrower.SIZE)
		world.remove_child(figure)
		_throwers.append(KoulovackaThrower.new(p, figure))
		world.add_child(_throwers[p])
		_marks.append(KoulovackaMark.new(p))
		world.add_child(_marks[p])
	crowd(KoulovackaPlace.FANS, 0.0, 1.1)


func _at(spot_2d: Vector2, height := 0.0) -> Vector3:
	return Vector3(spot_2d.x, height, spot_2d.y)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	_say(view)
	_sync_yard(view)
	_sync_balls(view)
	for p in 2:
		corner(p, "Bez sněhu!" if view.snow[p] == 0 else "Koule: %d" % view.snow[p])
		if news("thrown%d" % p, view.thrown[p]):
			_throwers[p].threw()
		if news("hits%d" % p, view.hits[p]):
			_smack(p)
	if news("splats", view.splats):
		Look.burst(world, view.splat_at, [Color.WHITE, Color("cfe2ff")] as Array[Color], 42, 3.8, 0.12, false, 0.8)
	if news("falls", view.falls):
		_collapse(view.fall_at)
	_view = view
	if view.over:
		_finale(view)


func _say(view: Dictionary) -> void:
	if view.phase == "pripravit":
		note("Kdo hodí tam, kam soupeř teprve běží, ten trefí.")
	elif view.phase == "hra" and view.scores[0] == view.need - 1 and view.scores[1] == view.need - 1:
		note("Další koule rozhodne.", Ui.GOLD)
	elif view.phase == "hra" and view.left < 10.0:
		note("Stánek zavírá, svařák došel.", Ui.GOLD)
	else:
		note("")


func _sync_yard(view: Dictionary) -> void:
	for i in _walls.size():
		var wall := _walls[i]
		if wall.hp == view.blocks[i]:
			continue
		wall.hp = view.blocks[i]
		for state in 3:
			wall.nodes[state].visible = state == wall.hp
	for i in _piles.size():
		_piles[i].set_meta("fill", view.piles[i] / float(Logic.PILE))


func _sync_balls(view: Dictionary) -> void:
	var alive := {}
	for b: Dictionary in view.balls:
		alive[b.id] = true
		if not _balls.has(b.id):
			var mark := KoulovackaMark.new(b.owner)
			world.add_child(mark)
			var shade := Shapes.add(world, Shapes.cone(0.27, 0.27, 0.01), Ui.NIGHT)
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_balls[b.id] = {node = Look.add(world, "koulovacka_koule", Vector3.ZERO, 0.0, 1.7), mark = mark, shade = shade}
		_balls[b.id].node.position = _at(b.pos, b.height)
		_balls[b.id].shade.position = _at(b.pos, 0.07)
		_balls[b.id].node.rotation = Vector3(b.done * 9.0, b.id, b.done * 5.0)
		_balls[b.id].mark.land(b.target, b.done)
	for id: int in _balls.keys():
		if not alive.has(id):
			_balls[id].node.queue_free()
			_balls[id].mark.queue_free()
			_balls[id].shade.queue_free()
			_balls.erase(id)


func _smack(p: int) -> void:
	var at := pawns[p].position + Vector3(0, 1.1, 0)
	pop(Vector3(clampf(at.x, -5.6, 5.6), 2.4, maxf(at.z, -2.0)), ["PLESK!", "ZA KRK!", "DO ZUBŮ!", "ŽUCH!"].pick_random(), Ui.PLAYER[1 - p], 0.85)
	Look.burst(world, at, [Color.WHITE, Color("dcebff"), Ui.PLAYER[1 - p]] as Array[Color], 80, 5.2, 0.15, false, 1.0)
	pawns[p].squash()
	shake(0.6)
	cheer(1.0)


func _collapse(at: Vector2) -> void:
	Look.burst(world, _at(at, 0.4), [Color.WHITE, Color("a9c8f5"), Color("cfe2ff")] as Array[Color], 70, 4.0, 0.2, false, 1.0)
	shake(0.35)


func _finale(view: Dictionary) -> void:
	var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
	if _outcome.is_empty():
		travel(Vector3(0, 6.6, 9.4), Vector3(0, 1.5, 0), 0.9)
	if not _avalanche:
		_avalanche = true
		if winner >= 0:
			_bury(1 - winner)
	present({winner = winner})


## Na poraženého se sesype zbytek dvora.
func _bury(p: int) -> void:
	var at := _at(STAGE * Vector2(-1 if p == 0 else 1, 1))
	var heap := Look.add(world, "koulovacka_hromada", at + Vector3(0, 9, 0.12), 0.4, 1.35)
	var t := create_tween()
	t.tween_interval(1.1)
	t.tween_property(heap, "position:y", 0.0, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_callback(func() -> void:
		shake(0.7)
		pawns[p].squash()
		Look.burst(world, at + Vector3(0, 0.7, 0), [Color.WHITE, Color("cfe2ff")] as Array[Color], 90, 4.6, 0.17, false, 1.1))


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for i in _piles.size():
		var fill: float = _piles[i].get_meta("fill", 1.0)
		var size := lerpf(_piles[i].scale.y, 0.35 + 0.65 * fill, 1.0 - exp(-delta * 8.0))
		_piles[i].scale = Vector3(0.6 + 0.4 * size, size, 0.6 + 0.4 * size)
	for p in 2:
		_show_player(p, delta)
	for f in fans:
		var to: Vector3 = pawns[int(_age / 2.5) % 2].position - f.position
		f.rotation.y = Smooth.angle(f.rotation.y, clampf(atan2(to.x, to.z), -0.8, 0.8), 4.0, delta)


func _show_player(p: int, delta: float) -> void:
	var at: Vector2 = _view.pos[p]
	var facing: Vector2 = _view.facing[p]
	var speed: float = _view.vel[p].length()
	var charge: float = _view.charge[p]
	if _view.over:
		at = _spots[p].lerp(STAGE * Vector2(-1 if p == 0 else 1, 1), 1.0 - exp(-delta * 3.5))
		speed = _spots[p].distance_to(at) / maxf(delta, 0.001)
		facing = Vector2.DOWN if speed < 1.0 else (at - _spots[p]).normalized()
		charge = -1.0
	_spots[p] = at
	var thrower := _throwers[p]
	thrower.move(at, speed, facing, charge, delta)
	thrower.carry(0 if _view.over else _view.snow[p] - int(charge >= 0.0))
	if not _view.over:
		thrower.pose(_view.dazed[p], _view.gather[p], charge, delta)
	pawns[p].visible = _view.over or not _view.safe[p] or _view.dazed[p] or fmod(_age, 0.18) < 0.12
	if charge >= 0.0 and _view.aim[p] != null:
		_marks[p].aim(at, _view.aim[p], 0.35 + 0.11 * at.distance_to(_view.aim[p]), Logic.HAND)
	else:
		_marks[p].visible = false
