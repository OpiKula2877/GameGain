class_name EstateLife
extends Node3D
## Co se na sídlišti hýbe samo: neony, sousedé za okny, holubi, kočka a pára.

const PIGEONS := 3
## Síla svitu trubic.
const NEON := 1.25

var _neons: Array[Node3D]
var _tubes: Array[StandardMaterial3D] = []
var _next := PackedFloat32Array()
var _broken := PackedFloat32Array()
var _people: Array[Node3D] = []
var _flying: Array[Node3D] = []
var _time := 0.0
var _random := RandomNumberGenerator.new()


func _init(neons: Array[Node3D], manholes: Array[Vector3]) -> void:
	_random.seed = 5
	_neons = neons
	for n in neons:
		_tubes.append(_own_material(n))
		_next.append(_random.randf_range(2.0, 14.0))
		_broken.append(0.0)
	_add_people()
	_add_birds()
	for m in manholes:
		var steam := Look.smoke(0.55, 14, 3.6, Color(0.72, 0.86, 0.82, 0.20))
		steam.position = m + Vector3(0, 0.1, 0)
		add_child(steam)
	var dust := Look.fireflies(46, Vector3(11, 2.0, 6))
	dust.position = Vector3(0, 3.0, 5.0)
	add_child(dust)


## Každý neon bliká sám, proto potřebuje vlastní materiál.
func _own_material(neon: Node3D) -> StandardMaterial3D:
	var letters := neon.get_node_or_null("Pismena") as MeshInstance3D
	if letters:
		return (letters.mesh as TextMesh).material
	for m: MeshInstance3D in neon.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			var mat: StandardMaterial3D = m.get_surface_override_material(i)
			if mat.resource_name.begins_with("neon_oranz"):
				mat = mat.duplicate()
				m.set_surface_override_material(i, mat)
				return mat
	return StandardMaterial3D.new()


func _add_people() -> void:
	for w: Array in [[2, 1, 0.9], [7, 3, 1.0], [11, 2, 0.95]]:
		var person := Look.add(self, "silueta", EstateTower.window(w[0], w[1]) + Vector3(0, -0.4, -0.11), 0.0, w[2])
		_people.append(person)


func _add_birds() -> void:
	for p: Array in [[-6.8, EstateGeometry.Y_ROOF + 0.35, -7.0, 0.4], [-6.2, EstateGeometry.Y_ROOF + 0.35, -7.0, -0.5],
			[-3.1, EstateGeometry.Y_ROOF + 0.35, -7.0, 0.1], [8.0, EstateGeometry.Y_ROOF + 0.35, -7.0, -0.2],
			[-12.6, 2.1, 9.4, 0.8], [3.9, EstateGeometry.Y_ARCADE + 0.05, 1.3, 2.4], [4.4, EstateGeometry.Y_ARCADE + 0.05, 1.0, -1.2]]:
		Look.add(self, "holub", Vector3(p[0], p[1], p[2]), p[3], 0.95)
	Look.add(self, "kocka", Vector3(0.2, EstateGeometry.Y_ARCADE + 0.07, 1.75), 0.5, 0.95)
	for i in PIGEONS:
		var bird := Look.model("holub_leti")
		for side: float in [-1.0, 1.0]:
			var wing := Look.model("holub_kridlo")
			wing.name = "Leve" if side < 0.0 else "Prave"
			wing.rotation.y = 0.0 if side > 0.0 else PI
			bird.add_child(wing)
		bird.set_meta("decor", "holub_leti")
		add_child(bird)
		_flying.append(bird)
	_move_birds()


func _process(delta: float) -> void:
	_time += delta
	_blink_neons(delta)
	_move_birds()
	for i in _people.size():
		# Chvíli postává u okna, pak zase odejde stranou.
		var phase := fposmod(_time * (0.045 + 0.013 * i) + 0.37 * i, 1.0)
		_people[i].visible = phase < 0.62
		var home := EstateTower.window([2, 7, 11][i], [1, 3, 2][i])
		_people[i].position.x = home.x + 0.1 * sin(_time * 0.7 + i * 2.0)


## Neon občas vynechá. Každý dvanáctý výpadek trvá déle.
func _blink_neons(delta: float) -> void:
	for i in _tubes.size():
		_next[i] -= delta
		if _next[i] <= 0.0:
			_broken[i] = _random.randf_range(0.25, 0.9)
			_next[i] = _random.randf_range(5.0, 17.0)
		_broken[i] = maxf(0.0, _broken[i] - delta)
		var full := NEON + 0.08 * sin(_time * 9.0 + i)
		_tubes[i].emission_energy_multiplier = full if _broken[i] <= 0.0 or fmod(_broken[i] * 11.0, 1.0) > 0.45 else 0.12


## Hejno krouží za panelákem, před kameru na střeše se neplete.
func _move_birds() -> void:
	for i in _flying.size():
		var t := _time * 0.32 + i * 0.34
		var middle := Vector3(1.0, 12.4 + 0.5 * i, -22.0)
		var bird := _flying[i]
		bird.position = middle + Vector3(cos(t) * (15.0 + i), sin(t * 2.3 + i) * 0.7, sin(t) * 5.0)
		var ahead := Vector3(-sin(t) * (15.0 + i), 0, cos(t) * 5.0)
		bird.rotation = Vector3(0, atan2(ahead.x, ahead.z), 0)
		bird.scale = Vector3.ONE * 1.9
		var flap := sin(_time * 15.0 + i * 2.0) * 0.75
		bird.get_node("Prave").rotation.z = flap
		bird.get_node("Leve").rotation = Vector3(0, PI, flap)
