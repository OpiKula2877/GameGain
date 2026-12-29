extends SceneScreen
## Hřiště za panelákem, obruč bez síťky a rukáv, který ukazuje vítr. Hráč hází zády ke kameře.

const Logic := preload("res://minihry/kos/logic.gd")
const SIZE := 1.6
const BOARD := Vector3(0, 0, -5.2)
const HOOP := Vector3(0, 3.05, -4.25)
const NEAR := 2.6
const FAR := 6.6
## O kolik metrů vedle míč dopadne při plné chybě do strany.
const ASIDE := 3.4
const BALL := 1.05
const GRAVITY := 12.0

var _view := {}
var _sock: Node3D
var _arrows: Array[MeshInstance3D] = []
var _litter: Array[Node3D] = []
var _hand: Node3D
var _flying: Node3D
## Míče, které už dohrály a jen se kutálejí: {node, speed, age}
var _loose: Array[Dictionary] = []
var _wind := 0.0
var _over := false


func _build() -> void:
	look(Vector3(2.9, 4.9, 11.0), Vector3(0.2, 2.2, -2.4))
	Look.add_night(world, 0.004)
	Look.plate(world, "asfalt", Vector2(60, 50), 0.35, Color("7d7f96"))
	_lines()
	Look.add(world, "kos_deska", BOARD)
	Look.add(world, "panelak_velky", Vector3(-9.5, 0, -17.0), 0.12, 1.0)
	Look.add(world, "hokejbal_dum", Vector3(8.0, 0, -13.0), -0.1)
	for x in 7:
		Look.add(world, "plot", Vector3(-9.0 + x * 3.0, 0, -8.6), 0.0, 1.5)
	Look.add(world, "strom", Vector3(-7.4, 0, -6.6), 0.4, 1.5)
	Look.add(world, "popelnice", Vector3(4.6, 0, -6.4), -0.4, 1.4)
	Look.add(world, "lavicka", Vector3(-4.7, 0, -4.4), 0.7, 1.5)
	_sock = Look.add(world, "kos_rukav", Vector3(3.1, 4.55, -5.4), 0.0, 1.15)
	Shapes.add(world, Shapes.cone(0.07, 0.05, 4.7), Color("8a90a8"), Vector3(3.1, 2.35, -5.4))
	spot(Vector3(-4, 9, 3), Vector3(0, 1.0, -3), Color("ffe0ae"), 9.0, 42.0)
	lamp(HOOP + Vector3(0, 2.4, 1.6), Color("ffd9a0"), 1.6, 5.0)
	crowd([Vector3(-5.2, 0, -2.6), Vector3(-3.6, 0, -5.6), Vector3(4.5, 0, -4.4), Vector3(5.4, 0, -2.6)], 0.0, 1.35)
	for f in fans:
		f.rotation.y = -0.16 * f.position.x
	for i in 3:
		var arrow := Shapes.add(world, Shapes.cone(0.2, 0.0, 0.34), Ui.PLAYER[1], Vector3.ZERO, Vector3.ZERO, 1.8)
		_arrows.append(arrow)
	for i in 12:
		var paper := Shapes.add(world, Shapes.box(Vector3(0.16, 0.01, 0.2)), [Color("f4ead2"), Color("ffd35e"), Color("9fd4e8")][i % 3])
		paper.position = Vector3(_random.randf_range(-7, 7), _random.randf_range(0.2, 3.6), _random.randf_range(-6, 1))
		_litter.append(paper)
	_hand = Look.add(world, "kos_mic", Vector3.ZERO, 0.0, BALL)


## Čáry na asfaltu: šestka a trojkový oblouk.
func _lines() -> void:
	var paint := Color("d8d2c4")
	for x in [-1.6, 1.6]:
		Shapes.add(world, Shapes.box(Vector3(0.09, 0.01, 4.2)), paint, Vector3(x, 0.01, -3.4))
	Shapes.add(world, Shapes.box(Vector3(3.29, 0.01, 0.09)), paint, Vector3(0, 0.01, -1.3))
	for i in 25:
		var a := PI * i / 24.0
		Shapes.add(world, Shapes.box(Vector3(0.75, 0.01, 0.09)), paint, HOOP * Vector3(1, 0, 1) + Vector3(cos(a) * 5.6, 0.01, sin(a) * 5.6), Vector3(0, PI / 2.0 - a, 0))


func _stand(need: float) -> Vector3:
	return Vector3(0, 0, HOOP.z + NEAR + need * FAR)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	var before := _view
	_view = view
	if first:
		actor(view.player, _stand(view.need), PI - 0.15, SIZE)
		corner(view.player, "")
		title("Koš")
		_wind = view.wind
	score(view.player, view.points, Logic.SHOTS)
	clock(view.left if view.phase == "hra" else -1.0, 15.0)
	countdown(view.left if view.phase == "priprava" else 0.0, "HÁZEJ!")
	if news("shots", view.shots):
		_throw()
	if _flying and view.flight >= 1.0:
		_land(before.last)
	if view.phase in ["vysledek", "konec"] and not _over:
		_over = true
		present({points = view.points}, ["Ani jeden. Míč je na střeše.", "Jeden koš!", "Dva koše!", "Tři ze tří!"][view.points])


func _throw() -> void:
	_flying = Look.add(world, "kos_mic", _hand.position, 0.0, BALL)
	pawns[0].reach("nahoru", 0.1)
	pawns[0].hop()


## Dráha míče: oblouk od hráče k obruči a k tomu chyba síly, směru a větru.
func _path(t: float) -> Vector3:
	var last: Dictionary = _view.last
	var from := pawns[0].position + Vector3(0.25, 2.3, -0.4)
	var to := HOOP
	to.z -= (last.power - _view.need) * FAR
	var p := from.lerp(to, t)
	p.x += last.side * ASIDE * t + _view.wind * ASIDE * t * t
	if last.hit:
		# Co se uznává, padá doprostřed obruče.
		p = p.lerp(HOOP, t * t * t)
	p.y += 4.0 * 2.1 * t * (1.0 - t)
	return p


func _land(last: Dictionary) -> void:
	var at := _flying.position
	var speed := Vector3(0, -2.5, 0)
	if last.hit:
		_flying.position = HOOP
		pop(HOOP + Vector3(0, 0.7, 0.6), "KOŠ!", Ui.LEAF, 0.7)
		Look.burst(world, HOOP, [Ui.GOLD, Ui.LEAF] as Array[Color], 40, 3.6, 0.09, true, 0.7)
		cheer(1.0)
		shake(0.3)
	elif at.distance_to(HOOP) < 1.3:
		pop(HOOP + Vector3(0, 0.7, 0.6), "OBRUČ!", Ui.GOLD, 0.6)
		shake(0.45)
		speed = Vector3(signf(at.x + 0.01) * 2.4, 3.0, 2.6)
	else:
		pop(HOOP + Vector3(clampf(at.x, -1.5, 1.5), 0.5, 0.6), "KRÁTKÝ!" if at.z > HOOP.z + 1.0 else ("DLOUHÝ!" if at.z < HOOP.z - 1.0 else "VEDLE!"), Ui.ROSE, 0.6)
		speed = Vector3(signf(at.x) * 1.6, -2.5, 1.0 if at.z < HOOP.z else -1.2)
	_loose.append({node = _flying, speed = speed})
	_flying = null
	pawns[0].reach("klid", 0.3)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_blow(delta)
	for ball in _loose:
		_roll(ball, delta)
	var pawn := pawns[0]
	if _flying:
		_flying.position = _path(_view.flight)
		_flying.rotate_x(-delta * 9.0)
	elif not _over:
		var goal := _stand(_view.need)
		pawn.stride(absf(goal.z - pawn.position.z) * 4.0, delta)
		pawn.position = Smooth.vec(pawn.position, goal, 7.0, delta)
	_hand.visible = _flying == null and not _over
	_hand.position = pawn.position + Vector3(0.72, 1.35 + 0.08 * sin(_age * 5.0), -0.5)


func _roll(ball: Dictionary, delta: float) -> void:
	var node: Node3D = ball.node
	ball.speed.y -= GRAVITY * delta
	node.position += ball.speed * delta
	node.rotate_x(ball.speed.z * delta * 3.0)
	var floor_at := 0.3 * BALL
	if node.position.y < floor_at:
		node.position.y = floor_at
		ball.speed = Vector3(ball.speed.x * 0.8, absf(ball.speed.y) * 0.62 if ball.speed.y < -0.8 else 0.0, ball.speed.z * 0.8)


## Vítr je vidět na rukávu, na šipkách pod košem a na papírech, které letí hřištěm.
func _blow(delta: float) -> void:
	_wind = Smooth.num(_wind, _view.wind, 5.0, delta)
	var power := clampf(absf(_wind) / 0.5, 0.0, 1.0)
	_sock.rotation = Vector3(0, 0.0 if _wind >= 0.0 else PI, -(1.0 - power) * 1.15 + sin(_age * 9.0) * 0.07 * power)
	for i in 3:
		_arrows[i].visible = absf(_wind) > [0.03, 0.17, 0.34][i]
		_arrows[i].position = HOOP + Vector3((i - 1) * 0.46 * signf(_wind), -1.0, 0.3)
		_arrows[i].rotation.z = -signf(_wind) * PI / 2.0
	for i in _litter.size():
		var paper := _litter[i]
		paper.position.x = wrapf(paper.position.x + _wind * (9.0 + i % 4) * delta, -8.0, 8.0)
		paper.position.y = clampf(paper.position.y + sin(_age * 2.0 + i) * delta * 0.5, 0.1, 4.0)
		paper.rotation += Vector3(3.0, 2.0, 1.0) * _wind * delta * 3.0
