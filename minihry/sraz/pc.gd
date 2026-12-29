extends SceneScreen
## Mlžné ráno na náměstí. Dokud se vybírá, stojí hráči v mlze a scéna sama neví, co je kolem.
## Po odhalení se mlha zvedne, spadnou špendlíky a figurky vyběhnou na svá místa.
##
## Celé odhalení se počítá z času v pohledu, takže po výpadku naskočí tam, kde právě je.

const Logic := preload("res://minihry/sraz/logic.gd")
const HOME := Vector3(3.3, 0, 8.0)
const SIZE := 1.45
## Kdy špendlíky dopadnou a figurky vyběhnou.
const RUN := 0.75
## Kdy se mlha začne vracet, aby se v ní náměstí vyměnilo.
const FOG_BACK := 5.0
## Kamera: [odkud, kam].
const WAITING := [Vector3(0, 3.1, 15.6), Vector3(0, 1.75, 0)]
const OVERVIEW := [Vector3(0, 9.6, 16.4), Vector3(0, 0.3, 1.7)]
const TOGETHER := [Vector3(0, 4.6, 14.6), Vector3(0, 1.75, 5.0)]

var _square: SrazSquare
var _pins: Array[Node3D] = []
var _view := {}
var _time := 0.0
## Čí mapa stojí: číslo kola, −1 nic.
var _shown := -1
var _front := 0.0
## Číslo místa, které kdo zvolil, −1 zaspal.
var _picks: Array[int] = [-1, -1]
var _shot: Array = WAITING
var _next_call := 2.0
## Jak daleko je po výhře závěrečné objetí, 0 až 1.
var _reunion := 0.0


func _build() -> void:
	look(WAITING[0], WAITING[1])
	_square = SrazSquare.new()
	world.add_child(_square)
	for p in 2:
		actor(p, _home(p), 0.0, SIZE)
		var pin := Look.add(world, "sraz_spendlik", Vector3.ZERO, 0.0, 1.05)
		Look.paint(pin, Ui.PLAYER[p], 0.35)
		pin.visible = false
		_pins.append(pin)
	crowd([Vector3(-3.6, 0, -8.6), Vector3(-1.4, 0, -9.0), Vector3(1.4, 0, -9.0), Vector3(3.6, 0, -8.6)], 0.0, 1.35)


func _home(p: int) -> Vector3:
	return HOME * Vector3(-1.0 if p == 0 else 1.0, 1, 1)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	title("Sraz %d ze %d" % [view.index + 1, view.rounds], Ui.CREAM)
	clock(view.left if view.phase == "volba" else -1.0, view.total)
	match view.phase:
		"volba":
			_wait_for_choice(view)
		"odhaleni":
			_time = Logic.SHOW_SECONDS - view.left
			_lay_out(view)
		"konec":
			_time = Logic.SHOW_SECONDS
			_lay_out(view)
	var met: bool = view.phase != "volba" and _time >= Logic.ARRIVE
	if first:
		_reunion = 1.0 if view.phase == "konec" else 0.0
		_square.set_fog(_fog_goal())
		_square.light_hearts(view.points if met else view.points - view.get("gain", 0))
		_shot = _shot_goal()
		look(_shot[0], _shot[1])
	if news("met", met) and met:
		_react(view)
	if met:
		_tell(view)
	if view.phase == "konec":
		_finish(view)


func _wait_for_choice(view: Dictionary) -> void:
	for p in 2:
		corner(p, "zapíchnuto" if view.answered[p] else "kouká do mapy")
		if news("answered%d" % p, view.answered[p]) and view.answered[p]:
			pawns[p].hop()
			pop(pawns[p].position + Vector3(0, 2.2, 0), "Už vím!", Ui.PLAYER[p], 0.42)
	note("Oba tajně na stejné místo. Bez mluvení." if view.index == 0 else "Potřeba jsou %d body, zatím %d" % [view.need, view.points])
	if _shown == -1:
		return
	_shown = -1
	_square.set_places([])
	verdict("")
	for p in 2:
		_pins[p].visible = false
		pawns[p].rise()
		pawns[p].slump(false)
		pawns[p].position = _home(p)


## Postaví mapu kola. Po výpadku uprostřed odhalení taky.
func _lay_out(view: Dictionary) -> void:
	if _shown == view.index:
		return
	_shown = view.index
	note("")
	verdict("")
	for p in 2:
		_picks[p] = view.places.find(view.choices[p][0]) if view.choices[p] != [] else -1
		corner(p, "na cestě" if _picks[p] >= 0 else "zaspáno")
	_front = SrazSquare.front_of(_picks[0], _picks[1])
	_square.set_places(view.places, _front)
	for p in 2:
		_pins[p].visible = _picks[p] >= 0


# --- Co je vidět v daném čase ---

func _fog_goal() -> Vector2:
	if _view.phase == "volba" or (_view.phase == "odhaleni" and _time > FOG_BACK and not _decided()):
		return SrazSquare.THICK
	return SrazSquare.THIN


func _decided() -> bool:
	return _view.points >= _view.need or _view.points + (_view.rounds - _view.index - 1) * Logic.MEETING < _view.need


func _shot_goal() -> Array:
	if _view.phase == "volba":
		return WAITING
	if _time >= Logic.ARRIVE - 0.4 and (_view.gain > 0 or _won()):
		return TOGETHER
	return OVERVIEW


func _won() -> bool:
	return _view.phase == "konec" and _view.points >= _view.need


## Kde má hráč v daném čase být: oběhne náměstí předem a zastaví se před svým místem.
func _stand(p: int, time: float) -> Vector3:
	var home := _home(p)
	if _picks[p] < 0:
		return home
	var goal := SrazSquare.at(_picks[p], _front) + Vector3(0, 0, SrazSquare.FRONT)
	if _picks[0] == _picks[1]:
		# Při setkání běží každý ze své strany a potkají se před místem.
		goal.x += (-1.0 if p == 0 else 1.0) * 0.62
	var t := clampf((time - RUN) / (Logic.ARRIVE - RUN), 0.0, 1.0)
	t = t * t * (3.0 - 2.0 * t)
	var from := Vector2(home.x, home.z)
	var to := Vector2(goal.x, goal.z)
	var turn := lerpf(from.angle(), to.angle(), t)
	# Kdyby běželi proti sobě, jeden obíhá blíž ke kameře.
	var reach := lerpf(from.length(), to.length(), t) + (0.75 * sin(t * PI) if p == 1 else 0.0)
	return Vector3(cos(turn), 0, sin(turn)) * reach


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_square.set_fog(_square.fog().lerp(_fog_goal(), 1.0 - exp(-delta * 2.6)))
	var goal := _shot_goal()
	_shot = [Smooth.vec(_shot[0], goal[0], 3.2, delta), Smooth.vec(_shot[1], goal[1], 3.2, delta)]
	look(_shot[0], _shot[1])
	if _won():
		_reunion = Smooth.num(_reunion, 1.0, 5.0, delta)
	for p in 2:
		if _view.phase == "volba":
			_look_around(p, delta)
		else:
			_drop_pin(p)
			_run(p, delta)
	_call_out(delta)


## Rozhlíží se do mlhy. Řídí to jen čas, ne volba.
func _look_around(p: int, delta: float) -> void:
	pawns[p].stride(0.0, delta)
	var side := 1.0 if p == 0 else -1.0
	pawns[p].rotation.y = Smooth.angle(pawns[p].rotation.y, side * (0.35 + 0.75 * sin(_age * 0.8 + p * 2.1)), 4.0, delta)
	pawns[p].reach("vpred", 0.3)


func _drop_pin(p: int) -> void:
	if _picks[p] < 0:
		return
	var shared := _picks[0] == _picks[1]
	var lean := (0.32 if p == 0 else -0.32) if shared else 0.0
	var fall := clampf(_time / RUN, 0.0, 1.0)
	var tip := _square.top(_view.places[_picks[p]])
	_pins[p].position = tip + Vector3(0, 7.0 * (1.0 - fall * fall) - 0.12, 0.05)
	var wobble := sin((_time - RUN) * 16.0) * 0.16 * exp(-(_time - RUN) * 4.0) if _time > RUN else 0.0
	_pins[p].rotation.z = lean + wobble


func _run(p: int, delta: float) -> void:
	var pawn := pawns[p]
	if _picks[p] < 0 and not _won():
		pawn.fall()
		return
	pawn.rise()
	var before := pawn.position
	pawn.position = _stand(p, _time).lerp(Vector3(-0.68 if p == 0 else 0.68, 0, 8.0), _reunion)
	var way := pawn.position - before
	pawn.stride(minf(way.length() / maxf(delta, 0.001) / SIZE, 4.6), delta)
	if _time < Logic.ARRIVE or (_reunion > 0.0 and _reunion < 0.97):
		pawn.face(Vector2(way.x, way.z), delta)
		pawn.reach("stranou", 0.2)
		return
	var other := pawns[1 - p].position - pawn.position
	if _view.gain == 0 and not _won():
		# Hledá očima, kde kdo je.
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, sin(_time * 2.6 + p * PI) * 0.9, 6.0, delta)
	else:
		# Napůl k druhému, napůl do kamery.
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, signf(other.x) * (0.9 if _view.gain == Logic.MEETING else 0.7), 8.0, delta)


# --- Reakce ---

func _react(view: Dictionary) -> void:
	_square.light_hearts(view.points)
	for i in range(view.points - view.gain, mini(view.points, SrazSquare.HEARTS.size())):
		Look.burst(world, _square.heart_place(i), [Color("ff3f74"), Color("ffd0dc")] as Array[Color], 26, 3.0, 0.11, false, 1.0)
	match int(view.gain):
		Logic.MEETING:
			var middle := (pawns[0].position + pawns[1].position) / 2.0
			confetti(middle + Vector3(0, 2.0, 0.4))
			Look.burst(world, middle + Vector3(0, 1.6, 0.3), [Color("ff3f74"), Color("ff9ab4")] as Array[Color], 40, 4.0, 0.2, false, 1.6)
			pop(middle + Vector3(0, 2.3, 0.4), "+2", Ui.LEAF, 0.8)
			for p in pawns:
				p.reach("nahoru")
				p.celebrate()
			shake(0.35)
			cheer()
		Logic.HEARD:
			for p in 2:
				pop(pawns[p].position + Vector3(0, 2.15, 0), "HALÓ?" if p == 0 else "TADY!", Ui.PLAYER[p], 0.6)
				pawns[p].hop()
				pawns[p].reach("nahoru")
			cheer(1.0)
		_:
			for p in 2:
				if _picks[p] >= 0:
					pop(pawns[p].position + Vector3(0, 2.15, 0), "Haló?" if p == 0 else "Kde jsi?", Ui.PLAYER[p], 0.5)
					pawns[p].slump()


func _tell(view: Dictionary) -> void:
	if view.phase == "konec":
		return
	if view.gain == Logic.MEETING:
		verdict("SETKÁNÍ!", Ui.LEAF)
	elif view.gain == Logic.HEARD:
		verdict("O kousek vedle", Ui.GOLD)
	elif view.choices.has([]):
		verdict("Někdo zaspal" if view.choices[0] != view.choices[1] else "Nikdo nepřišel", Ui.ROSE)
	else:
		verdict("Každý jinde", Ui.ROSE)
	note("Body %d ze %d" % [view.points, view.need], Ui.GOLD)
	for p in 2:
		if _picks[p] >= 0:
			corner(p, "na místě")


func _finish(view: Dictionary) -> void:
	note("")
	var won: bool = view.points >= view.need
	present({success = won}, "Konečně spolu!" if won else "Tak zase jindy.")


## Občas někdo zavolá do mlhy. Kdy a kdo, to je jen náhoda.
func _call_out(delta: float) -> void:
	if _view.phase != "volba":
		return
	_next_call -= delta
	if _next_call > 0.0:
		return
	_next_call = _random.randf_range(2.4, 4.2)
	var p := _random.randi() % 2
	if _view.answered[p]:
		return
	pop(pawns[p].position + Vector3(0, 2.1, 0), ["Haló?", "Kde to je?", "Vidíš něco?", "Mlha jak mlíko."][_random.randi() % 4], Ui.CREAM, 0.34)
