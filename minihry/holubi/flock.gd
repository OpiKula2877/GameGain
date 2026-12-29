class_name HolubiFlock
extends Node3D
## Hejno až 90 holubů kreslených najednou. Přiletí, sedí a zase uletí.

const SIZE := 1.55
## Sedící holub má v modelu nohy v nule, letící střed těla.
const BELLY := 0.17
const LANDING := 0.32
const LANDING_SPREAD := 0.2
const LEAVING := 1.15
const LEAVING_SPREAD := 0.35
const TINTS: Array[Color] = [Color(1.25, 1.25, 1.3), Color(1.25, 1.25, 1.3), Color(1.0, 1.0, 1.08), Color(1.45, 1.05, 0.85), Color(0.62, 0.62, 0.7), Color(1.9, 1.85, 1.75)]

static var _meshes := {}

var seats: Array[Vector3] = []

var _birds: Array[Dictionary] = []
var _state := ""
var _time := 0.0
var _age := 0.0
var _sat: MultiMesh
var _body: MultiMesh
var _wings: MultiMesh


func _init() -> void:
	_sat = _many("holub", 1)
	_body = _many("holub_leti", 1)
	_wings = _many("holub_kridlo", 2)


func _many(model: String, per_bird: int) -> MultiMesh:
	var holder := MultiMeshInstance3D.new()
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = true
	m.mesh = _merged(model)
	m.instance_count = 90 * per_bird
	m.visible_instance_count = 0
	holder.multimesh = m
	holder.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 40, 60))
	add_child(holder)
	return m


## Celý model v jedné síti, každý materiál jako jeden povrch.
static func _merged(model: String) -> ArrayMesh:
	if _meshes.has(model):
		return _meshes[model]
	var node := Look.model(model)
	var tools := {}
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var paint := m.get_surface_override_material(i)
			if not tools.has(paint):
				tools[paint] = SurfaceTool.new()
			var place := m.transform
			var up := m.get_parent()
			while up != node:
				place = (up as Node3D).transform * place
				up = up.get_parent()
			(tools[paint] as SurfaceTool).append_from(m.mesh, i, place)
	var out := ArrayMesh.new()
	for paint: StandardMaterial3D in tools:
		(tools[paint] as SurfaceTool).commit(out)
		var own: StandardMaterial3D = paint.duplicate()
		own.vertex_color_use_as_albedo = true
		out.surface_set_material(out.get_surface_count() - 1, own)
	node.free()
	_meshes[model] = out
	return out


func sitting() -> int:
	return _sat.visible_instance_count


func flying() -> int:
	return _body.visible_instance_count


## Hejno dosedne na daná místa. Bez animace už tam sedí.
func land(places: Array[Vector3], random: RandomNumberGenerator, animated: bool) -> void:
	seats = places
	_birds.clear()
	for at in places:
		var side := -1.0 if at.x + random.randf_range(-3.0, 3.0) < 0.0 else 1.0
		var away := Vector3(side * random.randf_range(9.0, 15.0), random.randf_range(3.5, 8.5), random.randf_range(-5.0, 5.0))
		_birds.append({at = at, away = away, delay = random.randf(), turn = random.randf_range(-1.1, 1.1),
				phase = random.randf_range(0.0, TAU), size = SIZE * random.randf_range(0.93, 1.07),
				tint = TINTS[random.randi() % TINTS.size()]})
	_begin("prilet" if animated else "sedi")


func leave() -> void:
	if _state in ["prilet", "sedi"]:
		_begin("odlet")


func vanish() -> void:
	seats = []
	_birds.clear()
	_begin("")


func _begin(state: String) -> void:
	_state = state
	_time = 0.0
	_place()


func advance(delta: float) -> void:
	_age += delta
	if _state == "":
		return
	_time += delta
	if _state == "prilet" and _time >= LANDING + LANDING_SPREAD:
		_state = "sedi"
	elif _state == "odlet" and _time >= LEAVING + LEAVING_SPREAD:
		vanish()
		return
	_place()


## Jak daleko od místa pták je: 0 sedí, 1 je pryč.
func _far(bird: Dictionary) -> float:
	match _state:
		"prilet":
			return 1.0 - clampf((_time - bird.delay * LANDING_SPREAD) / LANDING, 0.0, 1.0)
		"odlet":
			return clampf((_time - bird.delay * LEAVING_SPREAD) / LEAVING, 0.0, 1.0)
	return 0.0


func _place() -> void:
	var sat := 0
	var up := 0
	for i in _birds.size():
		var b := _birds[i]
		var far := _far(b)
		if far <= 0.0:
			# Občas zobne do tašky.
			var peck := maxf(0.0, sin(_age * 2.1 + b.phase * 3.0) - 0.86) * 4.0
			var pose := Basis.from_euler(Vector3(peck, b.turn + 0.25 * sin(_age * 0.7 + b.phase), 0)).scaled(Vector3.ONE * b.size)
			_sat.set_instance_transform(sat, Transform3D(pose, b.at))
			_sat.set_instance_color(sat, b.tint)
			sat += 1
			continue
		if far >= 1.0:
			continue
		var gone: float = far * far * 0.75 + far * 0.25
		var at: Vector3 = b.at + Vector3(0, BELLY * b.size + 0.5 * sin(far * PI), 0) + b.away * gone
		var way: Vector3 = b.away * (-1.0 if _state == "prilet" else 1.0)
		var turn := Basis(Vector3.UP, atan2(way.x, way.z)).scaled(Vector3.ONE * b.size)
		_body.set_instance_transform(up, Transform3D(turn, at))
		_body.set_instance_color(up, b.tint)
		var flap: float = sin(_age * 34.0 + b.phase) * 0.9
		for s in 2:
			_wings.set_instance_transform(up * 2 + s, Transform3D(turn * Basis.from_euler(Vector3(0, PI * s, flap)), at + Vector3(0, 0.05, 0)))
			_wings.set_instance_color(up * 2 + s, b.tint)
		up += 1
	_sat.visible_instance_count = sat
	_body.visible_instance_count = up
	_wings.visible_instance_count = up * 2
