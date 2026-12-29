class_name RollSheet
extends Node3D
## Obří papír s bylinkami. Z koryta se stočí do rolky a je na ní vidět všechno, co se nepovedlo:
## boule podle sypání, křivá osa podle motání a odchlíplý okraj podle lepení.
## Leží podél osy x, spodkem v počátku, tenký konec vlevo.

const Logic := preload("res://minihry/motani/logic.gd")
const LONG := 4.2
const SLICES := 30
const AROUND := 24
const HERB_AROUND := 14
const GIRTH := Vector2(0.27, 0.5)
## Nejvýš tolikrát za sekundu se síť přepočítá.
const RATE := 30.0

var smoking := false

var _fill: Array = []
var _shown_fill: Array = []
var _roll := 0.0
var _shown_roll := 0.0
var _sloppy := 0.0
var _seal := 0.0
var _shown_seal := 0.0
var _wet := 0.0
## Poražená rolka se na konci sama rozbalí.
var _slack := 0.0
var _paper: MeshInstance3D
var _herb: MeshInstance3D
var _filter: Node3D
var _ember: MeshInstance3D
var _smoke: GPUParticles3D
var _bumps: Array[float] = []
var _due := 0.0
var _last := []


func _init() -> void:
	var white := Look.world_surface("papir", 0.9, Color("fff6e2"))
	white.uv1_world_triplanar = false
	white.cull_mode = BaseMaterial3D.CULL_DISABLED
	white.vertex_color_use_as_albedo = true
	_paper = MeshInstance3D.new()
	_paper.material_override = white
	add_child(_paper)
	var green := Look.world_surface("listi", 0.9, Color(0.95, 1.3, 0.45))
	green.uv1_world_triplanar = false
	_herb = MeshInstance3D.new()
	_herb.material_override = green
	add_child(_herb)
	for i in (SLICES + 1) * HERB_AROUND:
		_bumps.append(0.5 + 0.5 * sin(i * 12.9898) * cos(i * 4.1414))
	_filter = Node3D.new()
	_filter.position = Vector3(-LONG / 2.0 + 0.16, GIRTH.x, 0)
	add_child(_filter)
	Shapes.add(_filter, Shapes.cone(GIRTH.x * 0.92, GIRTH.x * 0.92, 0.62), Color("d98f3e"), Vector3.ZERO, Vector3(0, 0, PI / 2.0))
	_ember = Shapes.add(self, Shapes.ball(GIRTH.y * 0.93), Color("ff5a14"), Vector3(LONG / 2.0 + 0.04, GIRTH.y, 0), Vector3.ZERO, 1.6)
	_ember.scale = Vector3(0.6, 1.1, 1.1)
	_smoke = Look.smoke(1.7, 60, 3.0, Color(0.74, 0.77, 0.78, 0.85))
	_smoke.position = Vector3(LONG / 2.0, GIRTH.y * 1.4, 0)
	_smoke.preprocess = 0.0
	_smoke.emitting = false
	add_child(_smoke)


## První stav platí hned, další se dohánějí plynule.
func show_state(fill: Array, roll: Array, seal: Array, now := false) -> void:
	_fill = fill
	_roll = roll[0]
	_sloppy = clampf((roll[1] - 0.012) / 0.08, 0.0, 1.0)
	_seal = seal[0] * clampf(1.0 - (seal[1] - 0.006) / 0.07, 0.15, 1.0) if seal[0] > 0.0 else 0.0
	_wet = seal[0]
	if now or _shown_fill.is_empty():
		_shown_fill = fill.duplicate()
		_shown_roll = _roll
		_shown_seal = _wet


## Jak daleko dojel jazyk po švu, 0 až 1.
func lick() -> float:
	return _shown_seal


## Horní hrana rolky v místě t.
func top(t: float) -> float:
	return lerpf(0.5, 2.0 * _radius(t), _shown_roll)


func collapse() -> void:
	_slack = 1.0


func _process(delta: float) -> void:
	if _shown_fill.is_empty():
		return
	for i in _fill.size():
		_shown_fill[i] = Smooth.num(_shown_fill[i], _fill[i], 10.0, delta)
	_shown_roll = Smooth.num(_shown_roll, _roll * (1.0 - 0.55 * _slack), 6.0 if _slack == 0.0 else 2.5, delta)
	_shown_seal = move_toward(_shown_seal, _wet, delta * 1.6)
	_filter.visible = _shown_roll > 0.75
	_ember.visible = smoking
	if _smoke.emitting != smoking:
		_smoke.emitting = smoking
	_due -= delta
	var state := [_shown_fill.map(func(v: float) -> float: return snappedf(v, 0.004)), snappedf(_shown_roll, 0.002), snappedf(_shown_seal, 0.004), _sloppy]
	if _due <= 0.0 and state != _last:
		_due = 1.0 / RATE
		_last = state
		_build_paper()
		_build_herb()


func _amount(t: float) -> float:
	var at := clampf(t * Logic.COLUMNS - 0.5, 0.0, Logic.COLUMNS - 1.001)
	return lerpf(_shown_fill[int(at)], _shown_fill[int(at) + 1], at - int(at))


func _radius(t: float) -> float:
	var goal := lerpf(0.5, 1.5, t)
	return lerpf(GIRTH.x, GIRTH.y, t) * clampf(sqrt(lerpf(1.0, _amount(t) / goal, 0.75)), 0.55, 1.45)


## Křivá osa: čím hůř zamotáno, tím víc se rolka kroutí.
func _axis(t: float) -> Vector2:
	return Vector2(absf(sin(t * 5.2)) * 0.16, sin(t * 7.4 + 0.6) * 0.3) * _sloppy * _shown_roll


func _build_paper() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for i in SLICES + 1:
		var t := i / float(SLICES)
		var r := _radius(t)
		var wide := TAU * lerpf(GIRTH.x, GIRTH.y, t) * 1.14
		var turn := lerpf(1.25, minf(wide / r, 8.0), _shown_roll)
		var bend := wide / turn
		var axis := _axis(t)
		var glued := t <= _shown_seal
		for j in AROUND + 1:
			var u := j / float(AROUND)
			var a := (u - 0.5) * turn
			var out := bend * (1.0 + 0.05 * u)
			# Nezalepený okraj odstává.
			if u > 0.84:
				out += (u - 0.84) / 0.16 * r * _shown_roll * (0.55 if not glued else 0.45 * (1.0 - _seal))
			var way := Vector2(-cos(a), sin(a))
			points.append(Vector3((t - 0.5) * LONG + 0.05 * _sloppy * sin(u * 9.0), bend + way.x * out + axis.x + 0.01, way.y * out + axis.y))
			normals.append(Vector3(0, way.x, way.y))
			colors.append(Color(1.0, 0.72, 0.3) if u > 0.93 and t <= _shown_seal and _shown_seal > 0.0 else (Color(0.93, 0.86, 0.7) if u > 0.93 else Color.WHITE))
	_paper.mesh = _mesh(points, normals, colors, SLICES, AROUND, true)


func _build_herb() -> void:
	var points := PackedVector3Array()
	var normals := PackedVector3Array()
	for i in SLICES + 1:
		var t := i / float(SLICES)
		var amount := _amount(t)
		var tip := sqrt(maxf(0.0, 1.0 - pow(absf(t * 2.0 - 1.0), 14.0)))
		var r := _radius(t) * 0.93
		var heap := 0.42 * amount
		var tall := lerpf(heap * 0.5, r, _shown_roll) * tip
		var wide := lerpf(minf(0.5, 0.16 + 0.34 * amount) if amount > 0.02 else 0.0, r, _shown_roll) * tip
		var middle := lerpf(heap * 0.5 + 0.02, _radius(t), _shown_roll)
		var axis := _axis(t)
		for j in HERB_AROUND + 1:
			var a := TAU * j / HERB_AROUND
			var bump := 1.0 + 0.24 * (_bumps[i * HERB_AROUND + j % HERB_AROUND] - 0.5) * (1.0 - 0.7 * _shown_roll)
			points.append(Vector3((t - 0.5) * (LONG + 0.1), maxf(0.015, middle + sin(a) * tall * bump + axis.x), cos(a) * wide * bump + axis.y))
			normals.append(Vector3((t - 0.5) * 0.5, sin(a), cos(a)).normalized())
	_herb.mesh = _mesh(points, normals, PackedColorArray(), SLICES, HERB_AROUND, false)


static func _mesh(points: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray, slices: int, around: int, flip: bool) -> ArrayMesh:
	var index := PackedInt32Array()
	for i in slices:
		for j in around:
			var a := i * (around + 1) + j
			var b := a + around + 1
			index.append_array([a, a + 1, b, b, a + 1, b + 1] if flip else [a, b, a + 1, b, b + 1, a + 1])
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = points
	data[Mesh.ARRAY_NORMAL] = normals
	if not colors.is_empty():
		data[Mesh.ARRAY_COLOR] = colors
	data[Mesh.ARRAY_INDEX] = index
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	return mesh
