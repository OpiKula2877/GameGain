extends SceneScreen
## Z hospody domů rozkopaným dvorem. Dokud se kreslí, stojí hráči pod vývěsním štítem a dvůr je tma.
## S bleskem se ukáže, kudy kdo jde, stopy rostou a společné kusy se nakonec rozzáří.
##
## Celé odhalení se počítá z času v pohledu, takže po výpadku naskočí tam, kde právě je.

const Logic := preload("res://minihry/cesta_domu/logic.gd")
const SIZE := 1.15
const START := 0.9
## Jak dlouho trvá, než zlatá záře přeběhne od hospody ke vchodu.
const SWEEP := 0.8
const LIGHTS_OUT := 5.3
## O kolik jde každý stranou od své čáry, aby se na společné cestě vešli vedle sebe: stopa a figurka navíc.
const ASIDE: Array[float] = [-0.13, 0.13]
const SHOULDER: Array[float] = [-0.26, 0.26]
## Kamera: [odkud, kam].
const AT_PUB := [Vector3(-3.4, 3.0, 7.6), Vector3(-6.0, 1.15, -0.6)]
const OVERVIEW := [Vector3(0, 12.9, 10.0), Vector3(0, 0, -1.35)]
const AT_DOOR := [Vector3(3.4, 4.4, 8.6), Vector3(6.2, 1.5, 0.0)]
const WAITING: Array[Vector3] = [Vector3(-6.55, 0, 1.75), Vector3(-4.75, 0, 0.85)]
const AT_HOME: Array[Vector3] = [Vector3(5.85, 0, 1.55), Vector3(7.15, 0, 1.75)]

var _ground: CestaGround
var _trails: Array[CestaTrail] = []
var _view := {}
var _time := 0.0
var _shown := -1
var _shot: Array = AT_PUB
var _next_talk := 1.6
## Ke které zastávce kdo dojde a v jaké části cesty: {id: [část, část]}. INF, když ji mine.
var _reached := {}


func _build() -> void:
	look(AT_PUB[0], AT_PUB[1])
	_ground = CestaGround.new()
	world.add_child(_ground)
	for p in 2:
		actor(p, WAITING[p], 0.0, SIZE)
		var trail := CestaTrail.new(Ui.PLAYER[p], 0.05 + 0.02 * p)
		world.add_child(trail)
		_trails.append(trail)
	crowd([Vector3(-1.5, 0, -6.3), Vector3(-0.3, 0, -6.4), Vector3(0.9, 0, -6.3), Vector3(2.0, 0, -6.4)], 0.0, 1.05)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	title("Cesta %d ze %d" % [view.index + 1, view.rounds], Ui.CREAM)
	clock(view.left if view.phase == "kresli" else -1.0, view.total)
	if view.phase == "kresli":
		_wait(view)
	else:
		_time = Logic.SHOW_SECONDS - (view.left if view.phase == "odhaleni" else 0.0)
		_lay_out(view)
	var done: bool = view.phase != "kresli" and _time >= Logic.ARRIVE
	if first:
		_shot = _shot_goal()
		look(_shot[0], _shot[1])
		_ground.set_light(_day_goal(), 0.0)
	if news("done", done) and done:
		_react(view)
	if done:
		_tell(view)
	if view.phase == "konec":
		note("")
		var good: bool = view.done >= view.need
		present({success = good}, "Oba doma!" if good else "Příště taxíkem.")


func _wait(view: Dictionary) -> void:
	for p in 2:
		corner(p, "už je doma" if view.answered[p] else "kreslí cestu")
		if news("answered%d" % p, view.answered[p]) and view.answered[p]:
			pawns[p].hop()
			pop(pawns[p].position + Vector3(0, 1.75, 0), "Trefím!", Ui.PLAYER[p], 0.34)
	note("Oba tajně stejnou cestou: jedna zelená zastávka, jedna fialová" if view.index == 0 else _sum(view))
	if _shown == -1:
		return
	_shown = -1
	verdict("")
	_ground.set_yard([], [])
	for p in 2:
		_trails[p].set_route(PackedVector3Array(), PackedByteArray())
		_trails[p].show_to(0.0, 0.0)
		pawns[p].rise()
		pawns[p].slump(false)
		pawns[p].position = WAITING[p]


## Postaví dvůr kola a obě trasy. Po výpadku uprostřed odhalení taky.
func _lay_out(view: Dictionary) -> void:
	if _shown == view.index:
		return
	_shown = view.index
	note("")
	verdict("")
	_ground.set_yard(view.stops, view.blocks)
	_reached.clear()
	for s: Dictionary in view.stops:
		_reached[s.id] = [INF, INF]
	for p in 2:
		corner(p, "na cestě" if not view.routes[p].is_empty() else "ani krok")
		var line := PackedVector3Array()
		for at: Vector2 in view.routes[p]:
			line.append(CestaGround.at(at))
		_trails[p].set_route(line, view.common[p], ASIDE[p])
		for s: Dictionary in view.stops:
			_reached[s.id][p] = _trails[p].part_near(CestaGround.at(s.at), CestaRoute.VISIT + ASIDE[1])


# --- Co je vidět v daném čase ---

## Kolik společné cesty už mají za všechny večery.
static func _sum(view: Dictionary) -> String:
	return "Společné cesty máte celkem %d %%, potřeba je %d %%" % [roundi(view.done * 100), roundi(view.need * 100)]


func _last_round() -> bool:
	var left: float = 1.0 - _view.shares.size() / float(_view.rounds)
	return left <= 0.0 or _view.done >= _view.need or _view.done + left < _view.need


func _day_goal() -> float:
	return 0.0 if _view.phase == "kresli" or (_time > LIGHTS_OUT and not _last_round()) else 1.0


func _shot_goal() -> Array:
	if _view.phase == "kresli":
		return AT_PUB
	return AT_DOOR if _view.phase == "konec" and _view.done >= _view.need else OVERVIEW


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	var goal := _shot_goal()
	_shot = [Smooth.vec(_shot[0], goal[0], 4.0, delta), Smooth.vec(_shot[1], goal[1], 4.0, delta)]
	look(_shot[0], _shot[1])
	_ground.set_light(Smooth.num(_ground.day(), _day_goal(), 5.0, delta), _lightning())
	if _view.phase == "kresli":
		for p in 2:
			_loiter(p, delta)
		_talk(delta)
		return
	for p in 2:
		_walk(p, delta)
	_mark_stops()


func _part() -> float:
	return clampf((_time - START) / (Logic.ARRIVE - START), 0.0, 1.0)


## Kruh pod zastávkou se obarví, až k ní někdo dojde. Dřív by prozradil, jak to dopadne.
func _mark_stops() -> void:
	for id: String in _reached:
		var who := [0, 1].filter(func(p: int) -> bool: return _reached[id][p] <= _part())
		if not who.is_empty():
			_ground.mark_stop(id, CestaTrail.GOLD if who.size() == 2 else Ui.PLAYER[who[0]])


## Dvě bliknutí na začátku odhalení.
func _lightning() -> float:
	if _view.phase != "odhaleni" or _time > 0.8:
		return 0.0
	return maxf(exp(-_time * 9.0), exp(-(_time - 0.28) * 7.0) * 0.8 if _time > 0.28 else 0.0)


## Před hospodou se to po čtvrtém pivu trochu houpe. Řídí to jen čas, ne kreslení.
func _loiter(p: int, delta: float) -> void:
	pawns[p].stride(0.0, delta)
	pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, (0.75 if p == 0 else -0.35) + 0.25 * sin(_age * 0.9 + p), 5.0, delta)
	pawns[p].sway(0.12 * sin(_age * 1.7 + p * 2.2))
	pawns[p].reach("klid", 0.3)


func _walk(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var trail := _trails[p]
	var part := _part()
	trail.show_to(part, clampf((_time - Logic.ARRIVE) / SWEEP, 0.0, 1.0))
	if _view.routes[p].is_empty():
		pawn.fall()
		return
	var goal := trail.at(part) + trail.right(part) * SHOULDER[p]
	if part <= 0.0:
		goal = WAITING[p].lerp(goal, clampf(_time / START, 0.0, 1.0))
	elif _view.answered[p]:
		# Doma se vejdou vedle sebe.
		goal = goal.lerp(AT_HOME[p], smoothstep(0.93, 1.0, part))
	var way := goal - pawn.position
	pawn.position = goal
	pawn.stride(minf(way.length() / maxf(delta, 0.001) / SIZE, 4.6), delta)
	if part < 1.0:
		pawn.rise()
		pawn.face(Vector2(way.x, way.z), delta)
		pawn.sway(0.16 * sin(_time * 7.0 + p * 1.7))
		pawn.reach("stranou", 0.2)
	elif _view.answered[p]:
		pawn.sway(0.0)
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.25 if p == 0 else -0.45, 8.0, delta)
	else:
		pawn.fall()


# --- Reakce ---

func _react(view: Dictionary) -> void:
	var good: bool = view.shares[-1] >= Logic.SHARE
	for p in 2:
		var over := pawns[p].position + Vector3(0, 1.7, 0)
		if not view.answered[p]:
			pop(over, "Chrrr…", Ui.PLAYER[p], 0.5)
		elif good:
			pawns[p].reach("nahoru")
			pawns[p].celebrate()
			confetti(over)
		else:
			pawns[p].slump()
	if good:
		cheer()
		shake(0.3)


func _tell(view: Dictionary) -> void:
	for p in 2:
		corner(p, "doma" if view.answered[p] else "spí venku")
	if view.phase == "konec":
		return
	if view.answered == [true, true]:
		# Číslo dobíhá spolu se zlatou září.
		var share: float = view.shares[-1] * clampf((_time - Logic.ARRIVE) / SWEEP, 0.0, 1.0)
		verdict("%d %% spolu" % roundi(share * 100), Ui.LEAF if view.shares[-1] >= Logic.SHARE else Ui.GOLD)
	else:
		verdict("Domů nikdo" if view.answered == [false, false] else "Doma jen jeden", Ui.ROSE)
	note(_sum(view), Ui.GOLD)


func _talk(delta: float) -> void:
	_next_talk -= delta
	if _next_talk > 0.0:
		return
	_next_talk = _random.randf_range(2.6, 4.4)
	var p := _random.randi() % 2
	if not _view.answered[p]:
		pop(pawns[p].position + Vector3(0, 1.7, 0), ["Kudy domů?", "Tam to znám.", "Škyt!", "Prší, nebo ne?"][_random.randi() % 4], Ui.CREAM, 0.27)
