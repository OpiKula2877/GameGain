extends SceneScreen
## Úl na zahradě. Ruka v česně, sklenice se plní a včely ztrácejí trpělivost.

const Logic := preload("res://minihry/med/logic.gd")
const EYE := Vector3(-0.3, 3.3, 8.6)
const AIM := Vector3(-0.3, 1.75, 0)
const HIVE := Vector3(1.9, 0, -0.2)
const HOLE := Vector3(0.7, 1.9, 0.7)
const JAR := Vector3(-4.0, 0.95, 1.0)
const JAR_SIZE := 1.75
## Figurka stojí na špalku, aby do česna dosáhla.
const THIEF := Vector3(-0.75, 0.56, 1.0)
const BEES := 14
const CALM := Color("ffbd14")
const ANGRY := Color("ff2a12")

var _hive: Node3D
var _bees: Array[Node3D] = []
var _honey: MeshInstance3D
var _view := {}
var _rage := 0.0
var _level := 0.0
var _swarm := 0.0


func _build() -> void:
	look(EYE, AIM)
	var back := HillBackdrop.new(Rect2(-11, -6, 22, 12), 4600, func(x: float, z: float) -> bool: return Vector2(x - HIVE.x, z - HIVE.z).length() > 1.7)
	world.add_child(back)
	back.forest(-9.0, -15.0, 19.0, 24)
	back.fence(Vector3(-11, 0, -4.6), Vector3(11, 0, -4.6), 1.5)
	back.put([["ker", -6.6, -3.2, 0.3, 1.5], ["ker", 6.4, -2.6, 1.3, 1.6], ["ker", -2.6, -3.4, 2.0, 1.1], ["trpaslik", 5.4, 0.2, -0.5, 1.1]])
	_hive = Look.add(world, "med_ul", HIVE, 0.62, 1.55)
	Look.add(world, "polena_spalek", Vector3(JAR.x, 0, JAR.z), 0.0, 1.18)
	Look.add(world, "polena_spalek", Vector3(THIEF.x, 0, THIEF.z), 1.0, 0.7)
	Look.add(world, "med_sklenice", JAR, 0.15, JAR_SIZE)
	_honey = Shapes.add(world, Shapes.cone(0.432, 0.432, 1.0), Color("f08200"), JAR, Vector3.ZERO, 0.22)
	_honey.visible = false
	for i in BEES:
		_bees.append(Look.shadowless(Look.add(world, "med_vcela", HOLE, 0.0, 0.42)))
	actor(game.active_player if game else 0, THIEF, 1.15, 1.75)


func _update(view: Dictionary) -> void:
	if _view.is_empty():
		title("Med")
		_level = _amount(view)
	_view = view
	var over: bool = view.phase in ["vysledek", "konec"]
	clock(view.left if view.phase == "hra" else -1.0, 14.0)
	corner(view.player, "medu: %d ze 3" % view.honey)
	countdown(view.left if view.phase == "priprava" else 0.0, "SAHEJ!")
	if over:
		note("")
	elif view.buzz:
		note("BZZZZZ! Možná planý poplach. Možná ne.", Ui.ROSE)
	else:
		note("Drž a včas pusť. Žihadlo vezme všechno.")
	if news("honey", view.honey) and view.honey > 0:
		pop(JAR + Vector3(1.2, 1.5, 1.0), ["", "+1", "+2", "PLNÁ!"][view.honey], Ui.GOLD, 0.8)
	if news("stung", view.stung) and view.stung:
		shake(1.0)
		pawns[0].fall()
	elif over and not view.stung:
		pawns[0].rise()
	if over:
		var text: String = "Žihadlo!" if view.stung else ["Ani lžička", "Na čaj to stačí", "Pořádná porce!", "Plná sklenice!"][view.points]
		present({points = view.points}, text)


## Výška medu ve sklenici, 0 až 1. Rysky na skle jsou hranice bodů.
func _amount(view: Dictionary) -> float:
	if view.stung:
		return 0.0
	var marks: Array[float] = [0.0, 0.29, 0.58, 0.87]
	for i in Logic.NEED.size():
		if view.time < Logic.NEED[i]:
			var from := Logic.NEED[i - 1] if i > 0 else 0.0
			return lerpf(marks[i], marks[i + 1], (view.time - from) / (Logic.NEED[i] - from))
	return minf(1.0, marks[3] + (view.time - Logic.NEED[2]) * 0.05)


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	var over: bool = _view.phase in ["vysledek", "konec"]
	var inside: bool = _view.time > 0.0 and not over
	var want := 1.0 if _view.buzz or _view.stung else clampf(_view.time / 9.0, 0.0, 0.6)
	_rage = Smooth.num(_rage, 0.1 if over and not _view.stung else want, 7.0, delta)
	_hive.rotation.z = sin(_age * 46.0) * 0.022 * _rage * _rage
	_level = Smooth.num(_level, _amount(_view), 8.0, delta)
	_honey.visible = _level > 0.01
	_honey.scale = Vector3(JAR_SIZE, maxf(0.01, _level * 1.1 * JAR_SIZE), JAR_SIZE)
	_honey.position = JAR + Vector3(0, 0.08 * JAR_SIZE + _honey.scale.y / 2.0, 0)
	_move_thief(inside, over, delta)
	_fly(delta)


## Ruka patří do česna, figurka se k úlu nakloní a při bzučení se klepe.
func _move_thief(inside: bool, over: bool, delta: float) -> void:
	var pawn := pawns[0]
	var goal := THIEF + (Vector3(0.42, 0, -0.1) if inside else Vector3.ZERO)
	if over:
		goal = Vector3(-1.5, 0, 2.3)
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 8.0, delta)
	elif inside:
		pawn.reach("vpred", 0.12)
		goal.x += sin(_age * 40.0) * 0.03 * _rage
	pawn.position = Smooth.vec(pawn.position, goal, 9.0, delta)


func _fly(delta: float) -> void:
	_swarm += delta * (1.0 + 2.6 * _rage)
	var center := HOLE + Vector3(0.8, 0.9, -0.2)
	if _view.stung:
		center = pawns[0].position + Vector3(0, 1.1, 0)
	var shade := snappedf(_rage, 0.1)
	for i in BEES:
		var bee := _bees[i]
		var a := _swarm * (0.9 + 0.13 * (i % 5)) * (1.0 if i % 2 == 0 else -1.0) + i * 1.7
		var r := (1.75 if not _view.stung else 0.9) + 0.45 * sin(_swarm * 0.7 + i * 2.1) - 0.35 * _rage
		var goal := center + Vector3(cos(a) * r * 1.25, 0.75 * sin(a * 1.3 + i) + 0.12 * sin(_age * 9.0 + i), sin(a) * r * 0.75 + 0.6)
		var before := bee.position
		bee.position = Smooth.vec(bee.position, goal, 6.0 + 6.0 * _rage, delta)
		var way := bee.position - before
		if Vector2(way.x, way.z).length() > 0.002:
			bee.rotation.y = Smooth.angle(bee.rotation.y, atan2(way.x, way.z), 10.0, delta)
		if bee.get_meta("shade", -1.0) != shade:
			bee.set_meta("shade", shade)
			Look.tint(bee, "lak_vcela", CALM.lerp(ANGRY, shade), shade * 0.6)
