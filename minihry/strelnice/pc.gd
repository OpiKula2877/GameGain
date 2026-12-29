extends SceneScreen
## Maringotka se střelnicí na louce. Terče plavou na plechových vlnách, zaměřovače mají barvu hráče.

const Logic := preload("res://minihry/strelnice/logic.gd")
const EYE := Vector3(0, 3.35, 12.4)
const AIM := Vector3(0, 3.35, 0)
## Rovina, ve které počítá logika. Terče stojí hlouběji, ale na obrazovce sedí na svém místě.
const FRONT := 0.3
const DEPTH := {"plechovka": -1.25, "kachna": -0.12, "mala": -0.75, "trpaslik": -0.95}
const SIZE := {"plechovka": 1.0, "kachna": 0.95, "mala": 0.78, "trpaslik": 0.95}
## O kolik je počátek modelu pod středem terče.
const FOOT := {"plechovka": 0.35, "kachna": 0.0, "mala": 0.0, "trpaslik": 0.5}
const SHOOTER := Vector3(2.7, 0, 3.1)
const SCALE := 1.35

var _targets := {}
var _cross: Array[Node3D] = []
var _guns: Array[Node3D] = []
var _kick: Array[float] = [0.0, 0.0]
var _view := {}


func _build() -> void:
	look(EYE, AIM)
	var back := HillBackdrop.new(Rect2(-11, 1.2, 22, 8), 3400)
	world.add_child(back)
	back.forest(-4.0, -10.0, 17.0, 22)
	Look.add(world, "strelnice_marinka")
	lamp(Vector3(-3.2, 4.2, 2.6), Color("ffd9a0"), 1.7, 8.0)
	lamp(Vector3(3.2, 4.2, 2.6), Color("ffd9a0"), 1.7, 8.0)
	back.put([["sud", -7.6, 0.6, 0.0, 1.3], ["ker", 8.0, -0.4, 0.0, 1.5]])
	crowd([Vector3(-7.4, 0, 2.6), Vector3(7.4, 0, 2.6)] as Array[Vector3], 0.0, 1.3)
	fans[0].rotation.y = 1.0
	fans[1].rotation.y = -1.0
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		actor(p, SHOOTER * Vector3(side, 1, 1), PI, SCALE)
		var gun := Look.add(world, "strelnice_puska", Vector3(SHOOTER.x * side + 0.42, 1.15, SHOOTER.z - 0.45), PI, 1.15)
		Look.paint(gun, Ui.PLAYER[p])
		_guns.append(gun)
		_cross.append(_crosshair(Ui.PLAYER[p]))


func _crosshair(color: Color) -> Node3D:
	var node := Node3D.new()
	world.add_child(node)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.29
	ring.outer_radius = 0.36
	var parts: Array[MeshInstance3D] = [Shapes.add(node, ring, color, Vector3.ZERO, Vector3(PI / 2.0, 0, 0)), Shapes.add(node, Shapes.ball(0.05), Color.WHITE)]
	for i in 4:
		var way := Vector2.from_angle(PI / 2.0 * i)
		parts.append(Shapes.add(node, Shapes.box(Vector3(0.24, 0.055, 0.03)), color, Vector3(way.x, way.y, 0) * 0.4, Vector3(0, 0, PI / 2.0 * i)))
	for m in parts:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var paint := m.material_override as StandardMaterial3D
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.no_depth_test = true
		paint.render_priority = 5
	return node


## Místo v hloubce z, které je na obrazovce tam, kde bod p v rovině logiky.
static func _at(p: Vector2, z: float) -> Vector3:
	return EYE + (Vector3(p.x, p.y, FRONT) - EYE) * (EYE.z - z) / (EYE.z - FRONT)


func _update(view: Dictionary) -> void:
	var first := _view.is_empty()
	_view = view
	show_rounds(view)
	note("Plechovka 1 · kachna 2 · malá 3 · zlatý trpaslík 5" if view.phase == "pripravit" or view.left > view.total - 8.0 else "")
	for t: Dictionary in view.targets:
		_show_target(t, first)
	for p in 2:
		if news("fired%d" % p, view.fired[p]):
			_fire(p, view.last[p])
	if view.phase == "ukaz" or view.phase == "konec":
		present({winner = -1 if view.scores[0] == view.scores[1] else int(view.scores[1] > view.scores[0])})


func _show_target(t: Dictionary, first: bool) -> void:
	if not _targets.has(t.id):
		_targets[t.id] = _new_target(t)
	var shown: Dictionary = _targets[t.id]
	var node: Node3D = shown.node
	shown.up = t.up
	shown.way = t.way
	node.position = _at(t.pos, DEPTH[t.kind]) - Vector3(0, FOOT[t.kind] * SIZE[t.kind], 0)
	if first:
		shown.tip = 0.0 if t.up else 1.0


func _new_target(t: Dictionary) -> Dictionary:
	var kind: String = t.kind
	var model: String = {"plechovka": "strelnice_plechovka", "trpaslik": "trpaslik"}.get(kind, "strelnice_kachna")
	var node := Look.add(world, model, Vector3.ZERO, 0.0, SIZE[kind])
	if kind == "trpaslik":
		_gild(node)
	elif kind == "mala":
		Look.tint(node, "lak_kachna", Color("ff7fb0"))
	return {node = node, kind = kind, up = t.up, way = t.way, tip = 0.0}


func _gild(node: Node3D) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("ffc83a")
	gold.metallic = 0.85
	gold.roughness = 0.28
	gold.emission_enabled = true
	gold.emission = Color("b86a00")
	gold.emission_energy_multiplier = 0.5
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		m.material_override = gold


func _fire(p: int, hit: String) -> void:
	_kick[p] = 1.0
	var gun := _guns[p]
	var muzzle: Vector3 = gun.global_transform * Vector3(0, 0.06, 1.25)
	Look.burst(world, muzzle, [Color("fff1cf"), Color("ffb03a"), Color("8a8290")] as Array[Color], 14, 2.2, 0.1, true, 0.35)
	pawns[p].squash(0.35)
	var at := _at(_view.shot_at[p], 0.2)
	if hit == "":
		Look.burst(world, at, [Color("c9c2d6"), Color("8a8290")] as Array[Color], 12, 1.8, 0.07, false, 0.5)
		return
	var points: int = Logic.POINTS[hit]
	pop(at + Vector3(0, 0.3, 0.6), "+%d" % points, Ui.PLAYER[p], 0.5 + 0.09 * points)
	var chips: Array[Color] = [Color("ffd35e"), Color.WHITE, Ui.PLAYER[p]]
	Look.burst(world, at, chips, 30 + 25 * points, 3.0 + points * 0.6, 0.09, hit == "trpaslik", 0.8)
	shake(0.1 + 0.13 * points)
	if hit == "trpaslik":
		cheer(1.2)
		pawns[p].hop()


func _process(delta: float) -> void:
	super(delta)
	if _view.is_empty():
		return
	for id: int in _targets:
		_stir_target(_targets[id], id, delta)
	for p in 2:
		_aim_gun(p, delta)


func _stir_target(shown: Dictionary, id: int, delta: float) -> void:
	var node: Node3D = shown.node
	shown.tip = move_toward(shown.tip, 0.0 if shown.up else 1.0, delta * (4.0 if shown.up else 7.0))
	# Za bočnicemi maringotky už terč vidět být nemá.
	var inside := absf(node.position.x) < 6.1
	node.visible = shown.tip < 0.98 and inside
	# Trefená plechovka odletí dozadu, kachna se sklopí na záda.
	node.rotation = Vector3(-shown.tip * PI / 2.0, 0, 0)
	match shown.kind:
		"trpaslik":
			node.visible = shown.up and inside
			node.rotation = Vector3(0, shown.way * 0.5, sin(_age * 16.0) * 0.16)
			node.position.y += absf(sin(_age * 16.0)) * 0.12
		"plechovka":
			node.position.y += sin(shown.tip * PI) * 0.6
		_:
			node.position.y += sin(_age * 3.0 + id * 1.3) * 0.05
			# Model plave doprava, doleva se zrcadlí.
			node.scale.x = SIZE[shown.kind] * (1.0 if shown.way > 0.0 else -1.0)


func _aim_gun(p: int, delta: float) -> void:
	var over: bool = _view.phase in ["ukaz", "konec"]
	var goal := _at(_view.aim[p], 1.6)
	_cross[p].visible = not over
	_cross[p].position = Smooth.vec(_cross[p].position, goal, 30.0, delta)
	_cross[p].scale = Vector3.ONE * (1.0 + 0.35 * (1.0 - _view.charge[p]))
	_kick[p] = move_toward(_kick[p], 0.0, delta * 6.0)
	var pawn := pawns[p]
	if over:
		_guns[p].visible = false
		pawn.rotation.y = Smooth.angle(pawn.rotation.y, 0.0, 7.0, delta)
		return
	pawn.reach("vpred")
	pawn.rotation.y = PI - _view.aim[p].x * 0.05 + pawn.position.x * 0.05
	var gun := _guns[p]
	gun.position = Vector3(pawn.position.x + 0.42, 1.2, SHOOTER.z - 0.45 + 0.22 * _kick[p])
	gun.look_at(_at(_view.aim[p], 0.0), Vector3.UP, true)
	gun.rotate_object_local(Vector3.RIGHT, -0.25 * _kick[p])
	gun.scale = Vector3.ONE * 1.15
