extends SceneScreen
## Pastvina shora, vzadu ohrada s bránou. Ovce poskakují, černá má svou hlavu.

const Logic := preload("res://minihry/ovce/logic.gd")
const EYE := Vector3(0, 11.0, 10.2)
const AIM := Vector3(0, 0, -0.35)
const SHEPHERD := 1.3
const SHEEP := 1.0
const BLACK := Color("4b4258")
## Čistě bílá by ve večerním slunci zářila jako žárovka.
const WHITE := Color("b9ae9f")

var _flock: Array[Node3D] = []
var _hops: Array[float] = []
var _view := {}


func _build() -> void:
	look(EYE, AIM)
	var back := HillBackdrop.new(Rect2(-11, -8, 22, 14), 6500)
	world.add_child(back)
	var f := Logic.FIELD
	var pen := Logic.PEN
	var y := f.position.y
	# Zadní plot má uprostřed díru a za ní je ohrada.
	back.fence(Vector3(f.position.x, 0, y), Vector3(pen.position.x, 0, y))
	back.fence(Vector3(pen.end.x, 0, y), Vector3(f.end.x, 0, y))
	back.fence(Vector3(pen.position.x, 0, pen.position.y), Vector3(pen.end.x, 0, pen.position.y))
	for x: float in [f.position.x, f.end.x]:
		back.fence(Vector3(x, 0, f.end.y), Vector3(x, 0, y))
	for x: float in [pen.position.x, pen.end.x]:
		back.fence(Vector3(x, 0, y), Vector3(x, 0, pen.position.y))
	Look.add(world, "ovce_brana", Vector3(0, 0, y), 0.0, 1.0)
	var straw := Look.plate(world, "trava", pen.size, 0.6, Color(2.0, 1.55, 0.7))
	straw.position = Vector3(pen.get_center().x, 0.02, pen.get_center().y)
	back.put([["chata", -7.6, -5.2, 0.5, 1.9], ["strom", 7.8, -5.0, 0.0, 1.6], ["jedle", 9.4, -3.4, 1.0, 1.5], ["jedle", -9.8, -2.6, 2.0, 1.4],
			["ker", -8.3, 1.6, 0.0, 1.3], ["ker", 8.4, 2.0, 2.0, 1.3], ["ufo_balik", -3.4, -3.4, 0.3, 1.0], ["ufo_balik", 3.5, -3.5, 1.2, 1.0]])
	crowd([Vector3(-5.0, 0, -3.3), Vector3(5.0, 0, -3.3)] as Array[Vector3], 0.0, 1.15)
	for p in 2:
		var pawn := actor(p, Vector3(-2.2 if p == 0 else 2.2, 0, 3.4), PI, SHEPHERD)
		var staff := Look.add(world, "ovce_hul", Vector3.ZERO, 0.0, 1.0)
		Look.paint(staff, Ui.PLAYER[p])
		pawn.hold(staff)
		staff.transform = Transform3D(Basis(Vector3.RIGHT, 0.12).scaled(Vector3.ONE * 0.72), Vector3(0.42, 0.55, 0.16))
	for i in Logic.FLOCK:
		_flock.append(Look.add(world, "ovce_ovce", Vector3.ZERO, 0.0, SHEEP))
		_hops.append(_random.randf() * TAU)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	if first:
		hud.sign(_names, "Ovce")
		for i in Logic.FLOCK:
			Look.tint(_flock[i], "vlna_rouno", BLACK if view.sheep[i].black else WHITE)
			_place(i, 1.0)
	title("V ohradě %d z %d" % [view.home, view.need], Ui.LEAF if view.home >= view.need else Ui.GOLD)
	clock(view.left if view.ready_in <= 0.0 and not view.over else -1.0, view.total)
	countdown(view.ready_in, "ŽEŇTE JE!")
	note("Ovce utíkají od vás. Obejděte je a tlačte k bráně." if view.ready_in > 0.0 else "")
	if news("home", view.home):
		var at := Vector3(Logic.GATE.x, 1.4, Logic.GATE.y)
		pop(at, "%d!" % view.home, Ui.LEAF, 0.9)
		Look.burst(world, at, [Color.WHITE, Color("f4ead2")] as Array[Color], 24, 3.0, 0.14, false, 0.8)
	for i in Logic.FLOCK:
		if view.sheep[i].black and news("whim", view.sheep[i].speed > 2.0 and not view.sheep[i].scared) and view.sheep[i].speed > 2.0 and not view.over:
			pop(_flock[i].position + Vector3(0, 1.3, 0), "NE.", Ui.ROSE, 0.5)
	if view.over:
		if _outcome.is_empty():
			travel(Vector3(0, 7.6, 5.6), Vector3(0, 0.4, -4.2), 0.01 if first else 1.2)
		present({success = view.success}, "Stádo je doma!" if view.success else "Ovce mají volno")


func _place(i: int, blend: float) -> void:
	var s: Dictionary = _view.sheep[i]
	var node := _flock[i]
	node.position.x = lerpf(node.position.x, s.pos.x, blend)
	node.position.z = lerpf(node.position.z, s.pos.y, blend)
	node.rotation.y = lerp_angle(node.rotation.y, atan2(s.facing.x, s.facing.y), minf(1.0, blend * 0.6))


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for i in Logic.FLOCK:
		_place(i, 1.0 - exp(-20.0 * delta))
		var fast := clampf(_view.sheep[i].speed / Logic.SHEEP_SPEED, 0.0, 1.0)
		_hops[i] += delta * (4.0 + 14.0 * fast)
		_flock[i].position.y = absf(sin(_hops[i])) * 0.26 * fast
		_flock[i].rotation.x = sin(_hops[i] * 2.0) * 0.1 * fast
	for p in 2:
		var pawn := pawns[p]
		var at: Vector2 = _view.pos[p]
		pawn.position = Smooth.vec(pawn.position, Vector3(at.x, 0, at.y), 22.0, delta)
		if _view.over:
			pawn.stride(0.0, delta)
			pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 7.0, delta)
			continue
		pawn.stride(_view.speed[p], delta)
		pawn.face(_view.facing[p], delta)
		pawn.reach("stranou")
