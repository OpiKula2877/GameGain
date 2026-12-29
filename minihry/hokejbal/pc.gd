extends SceneScreen
## Hokejbal pod okny. Celé hřiště je pořád vidět, po gólu se kamera jen přikloní k brance.

const Logic := preload("res://minihry/hokejbal/logic.gd")
const EYE := Vector3(0, 11.9, 9.0)
const AIM := Vector3(0, 0, -0.7)
## Kam si hráči stoupnou na vyhlášení, pod nápis.
const STAGE := Vector2(1.7, 2.3)
## Jak dlouho se po gólu běží a letí zpátky na vhazování.
const RETURN := 0.8

var _view := {}
var _runners: Array[HokejbalRunner] = []
var _goals: Array[HokejbalGoal] = []
var _ball: HokejbalBall
var _spots: Array[Vector2] = [Vector2.ZERO, Vector2.ZERO]
var _ball_spot := Vector2.ZERO
var _return := 0.0


func _build() -> void:
	look(EYE, AIM)
	Look.add_night(world, 0.004)
	HokejbalYard.build(world)
	for side: float in [-1.0, 1.0]:
		spot(Vector3(side * 8.0, 9.5, 5.5), Vector3(side * 1.6, 0, 0), Color("fff0cf"), 5.5, 46.0, side < 0.0)
		lamp(Vector3(side * 7.6, 3.4, -3.6), Color("ffe2a0"), 1.8, 7.0)
	lamp(Vector3(0, 2.6, -4.2), Color("ffc27a"), 1.6, 6.0)
	for p in 2:
		_goals.append(HokejbalGoal.new(p))
		world.add_child(_goals[p])
		var figure := actor(p, Vector3.ZERO, 0.0, HokejbalRunner.SIZE)
		world.remove_child(figure)
		_runners.append(HokejbalRunner.new(p, figure))
		world.add_child(_runners[p])
	_ball = HokejbalBall.new()
	world.add_child(_ball)
	crowd(HokejbalYard.WINDOWS, 0.0, 1.3)


func _update(view: Dictionary) -> void:
	show_rounds(view)
	title("Hokejbal", Ui.CREAM)
	_say(view)
	for p in 2:
		if news("shot%d" % p, view.shots[p]):
			_shot(p, view)
		if news("ram%d" % p, view.rams[p]):
			_ram(p)
		if news("hit%d" % p, view.hits[p]):
			_blow(p)
	if news("bounces", view.bounces) and view.ball_vel.length() > 7.0:
		_spark(view, 10)
	if news("saves", view.saves):
		_spark(view, 26)
		pop(_at(view.ball, 1.6), "TĚLEM!", Ui.CREAM, 0.6)
	if news("pops", view.pops):
		_spark(view, 26)
		pop(_at(view.ball, 1.2), "DOST PLKÁNÍ!", Ui.CREAM, 0.55)
	if news("scores", view.scores):
		_goal(view)
	if news("phase", view.phase) and view.phase == "pripravit":
		_kick_off()
	_view = view
	if view.over:
		if _outcome.is_empty():
			travel(Vector3(0, 6.6, 9.4), Vector3(0, 1.5, 0), 0.9)
		var winner := -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])
		for p in 2:
			_runners[p].proud = p == winner
		present({winner = winner})


func _say(view: Dictionary) -> void:
	if view.phase == "hra" and view.scores[0] == view.need - 1 and view.scores[1] == view.need - 1:
		note("Další gól rozhodne.", Ui.GOLD)
	elif view.phase == "hra" and view.left < 10.0:
		note("Sousedi už chtějí spát.", Ui.GOLD)
	else:
		note("")


func _at(spot_2d: Vector2, height: float) -> Vector3:
	return Vector3(clampf(spot_2d.x, -6.2, 6.2), height, spot_2d.y)


func _spark(view: Dictionary, amount: int) -> void:
	Look.burst(world, _at(view.ball, 0.3), [Color("ffd35e"), Color.WHITE, Color("ff8a3d")] as Array[Color], amount, 3.4, 0.1, true, 0.5)


func _shot(p: int, view: Dictionary) -> void:
	_runners[p].shoot()
	pawns[p].squash(0.35)
	if view.ball_vel.length() > 14.0:
		shake(0.35)
		_spark(view, 16)


func _ram(p: int) -> void:
	pawns[p].squash(0.3)
	Look.burst(world, pawns[p].position + Vector3(0, 0.15, 0), [Color("cfc6dd"), Color.WHITE] as Array[Color], 14, 2.2, 0.12, false, 0.5)


func _blow(p: int) -> void:
	var at := _at(Vector2(pawns[p].position.x, pawns[p].position.z), 1.4)
	pop(at + Vector3(0, 0.6, 0), ["BODY!", "BUCH!", "MANTINEL!"][_random.randi() % 3], Ui.PLAYER[1 - p], 0.65)
	Look.burst(world, at, [Color.WHITE, Color("ffe9c2"), Color("ffd35e")] as Array[Color], 40, 4.6, 0.13, false, 1.0)
	pawns[p].squash()
	shake(0.55)


func _goal(view: Dictionary) -> void:
	var scorer: int = view.last
	if scorer < 0:
		return
	var side := 1.0 if scorer == 0 else -1.0
	_goals[1 - scorer].celebrate()
	confetti(Vector3(side * 7.3, 1.6, 0))
	Look.burst(world, Vector3(side * 7.6, 0.6, 0), [Ui.PLAYER[scorer], Ui.PLAYER[scorer].lightened(0.4), Color.WHITE] as Array[Color], 90, 7.0, 0.16, true, 1.3)
	shake(0.9)
	cheer(1.9)
	if view.over:
		return
	verdict("GÓL!", Ui.PLAYER[scorer])
	pawns[scorer].reach("nahoru")
	pawns[scorer].celebrate()
	_runners[scorer].proud = true
	pawns[1 - scorer].slump()
	travel(EYE + Vector3(side * 0.7, -0.5, -0.4), AIM + Vector3(side * 0.35, 0, 0), 0.45)


func _kick_off() -> void:
	travel(EYE, AIM, 0.6)
	_return = RETURN
	for p in pawns:
		p.slump(false)
		p.reach("vpred", 0.2)
	for r in _runners:
		r.proud = false


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_return = maxf(0.0, _return - delta)
	for p in 2:
		var at: Vector2 = _view.pos[p]
		var facing: Vector2 = _view.facing[p]
		var speed: Vector2 = _view.vel[p]
		var before := _spots[p]
		if _view.over:
			at = before.lerp(STAGE * Vector2(-1 if p == 0 else 1, 1), 1.0 - exp(-delta * 3.0))
			speed = (at - before) / maxf(delta, 0.001)
			facing = Vector2.DOWN if speed.length() < 1.0 else speed.normalized()
		elif _return > 0.0:
			at = before.lerp(at, 1.0 - exp(-delta * 9.0))
			speed = (at - before) / maxf(delta, 0.001)
		_spots[p] = at
		_runners[p].move(at, speed, facing, _view.charge[p], delta)
		if _view.dazed[p]:
			pawns[p].reach("stranou", 0.1)
		elif _view.phase == "hra":
			pawns[p].reach("vpred", 0.15)
	_ball_spot = _ball_spot.lerp(_view.ball, 1.0 - exp(-delta * 7.0)) if _return > 0.0 else _view.ball
	_ball.roll(_ball_spot, _view.ball_vel, delta)
	_ball.position.y = sin(_return / RETURN * PI) * 1.6
	_ball.visible = not _view.over or _view.ball.length() > 3.5
	for f in fans:
		var to: Vector3 = _ball.position - f.position
		f.rotation.y = Smooth.angle(f.rotation.y, clampf(atan2(to.x, to.z), -0.9, 0.9), 5.0, delta)
