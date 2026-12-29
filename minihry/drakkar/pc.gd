extends SceneScreen
## Loď zůstává před kamerou a řeka teče k divákovi.

const Course := preload("res://minihry/drakkar/course.gd")
const EYE := Vector3(0, 6.6, 9.6)
const AIM := Vector3(0, 0.4, -4.6)
const BOAT := 0.8
const DROPS: Array[Color] = [Color("e8fbff"), Color("8fd8ea")]
const ICE: Array[Color] = [Color("ffffff"), Color("bfe6f5"), Color("8fc4dc")]
## Odpočatá poloha vesla a jak daleko sahá záběr.
const SWEEP := 0.55

var _course: Course
var _boat: Node3D
var _oars: Array[Node3D] = []
var _pull: Array[float] = [9.0, 9.0]
var _view := {}
var _at := 0.0
var _rock := 0.0


func _build() -> void:
	look(EYE, AIM)
	world.add_child(ValhallaSky.new(false))
	_course = Course.new()
	world.add_child(_course.water())
	world.add_child(_course)
	for m: Array in [[-62, -90, 40, 27, 0.4], [-30, -112, 34, 31, 2.1], [58, -92, 42, 30, 3.0], [28, -115, 36, 26, 5.0], [0, -130, 46, 22, 0.9]]:
		var peak := Look.shadowless(Look.add(world, "valhala_hora", Vector3(m[0], -1.5, m[1]), m[4]))
		peak.scale = Vector3(m[2] * 0.75, m[3], m[2] * 0.75)
	_boat = Look.add(world, "drakkar_lod", Vector3(0, -0.3 * BOAT, 0), 0.0, BOAT)
	for p in 2:
		_seat(p)


## Veslaři sedí zády k přídi, tedy čelem k divákovi.
func _seat(p: int) -> void:
	var side := -1.0 if p == 0 else 1.0
	var bench := 0.95 if p == 0 else -0.35
	var pawn := actor(p, Vector3(side * 0.36, 0.54, bench), 0.0, 1.08, _boat)
	pawn.ring.visible = false
	pawn.reach("vpred", 0.01)
	for z: float in [bench + 0.35, bench - 0.5]:
		var oar := Look.add(_boat, "drakkar_veslo", Vector3(side * 0.62, 0.86, z))
		Look.paint(oar, Ui.PLAYER[p])
		oar.set_meta("side", side)
		oar.set_meta("player", p)
		_oars.append(oar)


func _update(view: Dictionary) -> void:
	if _view.is_empty():
		_at = view.s
		_course.build(view)
		crowd([Vector3(-4.0, 0.7, 0.9), Vector3(-1.4, 0.7, 0.5), Vector3(1.4, 0.7, 0.5), Vector3(4.0, 0.7, 0.9)] as Array[Vector3])
		for fan in fans:
			fan.reparent(_course.dock, false)
	_view = view
	_course.follow(view)
	title("Do mola %d m" % ceili((1.0 - view.along) * Course.Logic.LENGTH))
	clock(view.left, view.total)
	countdown(view.ready_in, "VESLUJ!")
	for p in 2:
		corner(p, "levý bok" if p == 0 else "pravý bok")
		if news("strokes%d" % p, view.strokes[p]):
			_stroke(p)
	if news("together", view.together) and view.together % 4 == 1:
		pop(_boat.position + Vector3(0, 2.2, 0), "HEJ RUP!", Ui.GOLD, 0.45)
	if news("holes", view.holes):
		_bump(view)
	if view.phase == "konec":
		note("")
		present({success = view.why == "molo"}, {"molo": "Na molu!", "potopa": "Glo glo glo…", "pozde": "Pozdě!"}[view.why])
	elif view.phase == "plavba" and view.left > view.total - 5.0:
		note("Oba naráz = rovně. Levý točí doprava, pravý doleva.")
	else:
		note("Díry v lodi: %d, pátá ji potopí." % view.holes if view.phase == "plavba" else "")


func _stroke(p: int) -> void:
	_pull[p] = 0.0
	pawns[p].squash(0.4)
	var side := -1.0 if p == 0 else 1.0
	Look.burst(world, _boat.position + Vector3(side * 2.0, 0.2, 0.4).rotated(Vector3.UP, _boat.rotation.y), DROPS, 14, 2.2, 0.1, false, 0.6)


func _bump(view: Dictionary) -> void:
	var at := Vector3(view.bump_at.x, 0.4, view.s - view.bump_at.y)
	Look.burst(world, at, ICE, 46, 5.0, 0.2, false, 0.9)
	pop(at + Vector3(0, 1.0, 0), ["KŘUP!", "PRÁSK!", "AU, PRKNO!"][_random.randi() % 3], Ui.ROSE, 0.7)
	_rock = 1.0
	shake(0.8)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	_at = Smooth.num(_at, _view.s, 16.0, delta)
	_course.slide(_at, delta)
	_rock = Smooth.num(_rock, 0.0, 2.4, delta)
	var sunk: bool = _view.why == "potopa"
	_boat.position.x = Smooth.num(_boat.position.x, _view.x, 16.0, delta)
	_boat.position.y = Smooth.num(_boat.position.y, -1.5 if sunk else -0.3 * BOAT - 0.05 * _view.holes + 0.05 * sin(_age * 2.1), 1.6 if sunk else 8.0, delta)
	_boat.rotation.y = lerp_angle(_boat.rotation.y, -_view.heading, 1.0 - exp(-12.0 * delta))
	_boat.rotation.z = 0.03 * sin(_age * 1.6) + 0.22 * _rock * sin(_age * 13.0) + (0.25 if sunk else 0.0)
	for p in 2:
		_pull[p] += delta
	for oar in _oars:
		_swing(oar)


## Záběr: list ve vodě jde dozadu, pak se vrací vzduchem.
func _swing(oar: Node3D) -> void:
	var t: float = _pull[oar.get_meta("player")]
	var sweep := SWEEP
	var lift := 0.12
	if t < 0.24:
		sweep = lerpf(SWEEP, -SWEEP, smoothstep(0.0, 0.24, t))
		lift = -0.36
	elif t < 0.52:
		sweep = lerpf(-SWEEP, SWEEP, smoothstep(0.24, 0.52, t))
	# Kladný výkyv míří k přídi. Levé veslo je pravé otočené o půl kruhu.
	if oar.get_meta("side") > 0.0:
		oar.rotation = Vector3(0, sweep, lift)
	else:
		oar.rotation = Vector3(0, PI - sweep, lift)
