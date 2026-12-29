extends SceneScreen
## Koupelna se dvěma vanami. Každý loví svého kapra, voda teče na podlahu a vítěz zvedne úlovek nad hlavu.

const Logic := preload("res://minihry/kapr/logic.gd")
const EYE := Vector3(0, 5.5, 12.4)
const AIM := Vector3(0, 2.35, 0)
const SIZE := 1.65
const STOOL := Vector3(6.35, 0.8, 0.25)
const DROPS: Array[Color] = [Color("e8fbff"), Color("8fe2ee"), Color("5cc9dc")]
const FLIGHT := 0.9
## Úlovek nad hlavou, v měřítku figurky.
const OVERHEAD := Vector3(0, 1.5, 0.06)

var _room: CarpBathroom
var _tubs: Array[CarpTub] = []
var _view := {}
var _splash: Array[float] = [0.0, 0.3]
var _winner := -1
var _done := false
var _fly := 0.0
var _fly_from := Vector3.ZERO
var _held := false


func _build() -> void:
	look(EYE, AIM)
	_room = CarpBathroom.new()
	world.add_child(_room)
	for p in 2:
		var tub := CarpTub.new(p)
		world.add_child(tub)
		_tubs.append(tub)
		actor(p, _stand(p), -tub.side * 0.95, SIZE)
	crowd([Vector3(-0.62, 0, -1.7), Vector3(0.62, 0, -1.7), Vector3(-5.6, 0, -2.0), Vector3(5.6, 0, -2.0)] as Array[Vector3], 0.0, 1.45)
	for fan in fans:
		fan.rotation.y = -signf(fan.position.x) * 0.25


func _stand(p: int) -> Vector3:
	return STOOL * Vector3(-1.0 if p == 0 else 1.0, 1, 1)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		hud.sign(_names, "Kapr ve vaně")
		title("")
	clock(view.left if view.ready_in <= 0.0 and not view.over else -1.0, Logic.SECONDS)
	countdown(view.ready_in, "NA RYBY!")
	_room.flood(clampf(maxf(1.0 - view.left / Logic.SECONDS, view.pulled.max() * 0.95), 0.0, 1.0))
	for p in 2:
		_tubs[p].show_state(view.state[p], view.tension[p], view.force, view.pulled[p])
		if first:
			_tubs[p].settle()
		corner(p, "venku z vany: %d %%" % floori(view.pulled[p] * 100.0))
		_tell(view, p)
	if view.over:
		_finish(view, first)
	else:
		note(_advice(view))


func _advice(view: Dictionary) -> String:
	if view.ready_in > 0.0 or not view.state.has("boj"):
		return "Po záběru klepnout. Kdo klepe naslepo, kapra plaší."
	return "Zelená táhne, červená trhá."


func _tell(view: Dictionary, p: int) -> void:
	var tub := _tubs[p]
	var pawn := pawns[p]
	var above := tub.above()
	if news("scares%d" % p, view.scares[p]):
		pop(above, "PLÁCH", Ui.MUTED, 0.45)
		_spray(above, 24, 3.5)
	if news("snaps%d" % p, view.snaps[p]):
		pop(above + Vector3(0, 0.9, 0.3), "PRÁSK!", Ui.ROSE, 0.85)
		_spray(above, 90, 6.5)
		shake(0.6)
		pawn.fall()
	if not news("state%d" % p, view.state[p]):
		return
	match view.state[p]:
		"zabral":
			pop(above + Vector3(0, 0.6, 0.3), "ZÁBĚR!", Ui.GOLD, 0.7)
			_spray(above, 45, 4.5)
			pawn.rise()
			pawn.hop()
		"boj":
			var fast: bool = view.bonus[p] > 0.6
			pop(above + Vector3(0, 0.9, 0.3), "BLESKOVÝ ZÁSEK!" if fast else "ZÁSEK!", Ui.LEAF, 0.6)
			_spray(above, 80, 6.0)
			shake(0.35)
			pawn.squash(0.6)
		"ceka":
			pawn.rise()


func _spray(at: Vector3, amount: int, speed: float) -> void:
	Look.burst(world, at + Vector3(0, -0.4, 0), DROPS, amount, speed, 0.12, false, 1.1)


func _finish(view: Dictionary, first: bool) -> void:
	note("")
	if _done:
		return
	_done = true
	_winner = -1 if view.pulled[0] == view.pulled[1] else (0 if view.pulled[0] > view.pulled[1] else 1)
	for p in 2:
		_tubs[p].leaping = p != _winner
		pawns[p].rise()
	if _winner >= 0:
		var tub := _tubs[_winner]
		tub.catch_it()
		_fly_from = tub.carp.position
		_fly = 1.0 if first else 0.0
		if not first:
			_spray(tub.above(), 160, 9.0)
			shake(0.9)
		var spot := _stand(_winner)
		travel(Vector3(spot.x * 0.6, 5.2, 12.2), Vector3(spot.x * 0.6, 3.9, 0), 0.01 if first else 0.9)
	present({winner = _winner})


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for p in 2:
		if _done:
			_after(p, delta)
		else:
			_fish(p, delta)


## Zápřah: figurka se zaklání podle napětí a kapr kolem sebe cáká.
func _fish(p: int, delta: float) -> void:
	var pawn := pawns[p]
	var side := _tubs[p].side
	var fight: bool = _view.state[p] == "boj"
	if pawn.down:
		return
	pawn.reach("vpred")
	var tension: float = _view.tension[p] if fight else 0.0
	pawn.sway(-side * (0.32 * tension + (0.03 * sin(_age * 17.0) if fight else 0.0)))
	pawn.stride(1.2 * _view.force if fight else 0.0, delta)
	_splash[p] -= delta
	if fight and _splash[p] <= 0.0:
		_splash[p] = lerpf(0.55, 0.16, _view.force)
		_spray(_tubs[p].above() + Vector3(-side * 0.7, 0, 0), roundi(lerpf(10, 34, _view.force)), lerpf(3.0, 6.0, _view.force))


func _after(p: int, delta: float) -> void:
	var tub := _tubs[p]
	var pawn := pawns[p]
	pawn.sway(0.0)
	pawn.stride(0.0, delta)
	pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 6.0, delta)
	if p != _winner:
		_splash[p] -= delta
		if _splash[p] <= 0.0:
			_splash[p] = 0.6
			_spray(tub.above(), 40, 5.5)
		return
	tub.wag(0.6)
	if _held:
		return
	_fly = minf(1.0, _fly + delta / FLIGHT)
	var over := _stand(p) + OVERHEAD * SIZE
	tub.carp.position = _fly_from.lerp(over, _fly) + Vector3(0, sin(_fly * PI) * 1.9, 0)
	tub.carp.rotation = Vector3(0, lerp_angle(tub.side * 1.27, -tub.side * 0.95, _fly), TAU * _fly)
	if _fly >= 1.0:
		_held = true
		pawn.hold(tub.carp)
		tub.carp.position = OVERHEAD
