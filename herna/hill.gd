class_name Hill
extends BoardMap
## Kopec se spirálovou cestou.

var _angle := 0.0


func _path(length: int) -> PackedVector3Array:
	return HillGeometry.points(length)


func _build_surroundings() -> void:
	Look.add_evening(self)
	_build_terrain()


func _place_camera() -> void:
	_camera.position = Vector3(20, 13, 14)
	# Přisvítí figurky, když stojí ve stínu kopce.
	var torch := OmniLight3D.new()
	torch.light_color = Color("ffe6c8")
	torch.light_energy = 1.1
	torch.light_specular = 0.15
	torch.omni_range = 9.0
	torch.omni_attenuation = 0.6
	_camera.add_child(torch)


func _view(delta: float) -> Array[Vector3]:
	_angle += delta * 0.08
	if _follow < 0:
		return [Vector3(cos(_angle) * 20.0, 13.0, sin(_angle) * 20.0), Vector3(0, 3.0, 0)]
	var look := _pawns[_follow].position + Vector3(0, 0.8, 0)
	_angle = atan2(look.z, look.x) + 0.35
	var r := Vector2(look.x, look.z).length() + 5.3
	return [Vector3(cos(_angle) * r, look.y + 3.1, sin(_angle) * r), look]


func _build_terrain() -> void:
	add_child(Ground.new(_decor))
	var flies := Look.fireflies(110, Vector3(13, 3.0, 13))
	flies.position.y = 3.6
	add_child(flies)


func _build_goal(p: Vector3) -> void:
	var couch := Look.add(self, "gauc", Vector3(0, HillGeometry.HEIGHT, 0), atan2(p.x, p.z), 1.15)
	var l := _text("GAUČ", 72, Ui.GOLD)
	l.position = Vector3(0, 1.45, 0)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	couch.add_child(l)
	var lamp := OmniLight3D.new()
	lamp.light_color = Ui.GOLD
	lamp.light_energy = 0.6
	lamp.light_specular = 0.1
	lamp.omni_range = 5.0
	lamp.position = Vector3(0, 2.0, 0.6)
	couch.add_child(lamp)


func _on_ground(a: float, r: float) -> Vector3:
	return Vector3(cos(a) * r, Ground.height(a, r) - 0.03, sin(a) * r)


func _build_scenery() -> void:
	_build_village()
	_build_forest()
	_build_hillside()


## Chaty s plotem a za nimi paneláky.
func _build_village() -> void:
	for i in 9:
		var a := TAU * i / 9.0 + _decor.randf_range(-0.18, 0.18)
		var r := _decor.randf_range(19.0, 22.0)
		var hut := Look.add(self, "chata", _on_ground(a, r), PI / 2.0 - a + PI + _decor.randf_range(-0.4, 0.4), 1.35)
		hut.set_meta("big", 1.4)
		var smoke := Look.smoke(0.42, 14, 5.0)
		smoke.position = Vector3(0.32, 1.78, -0.22)
		hut.add_child(smoke)
		for k: int in [-1, 0, 1]:
			var fa := a + 0.082 * k + 0.02
			Look.add(self, "plot", _on_ground(fa, r - 2.3), PI / 2.0 - fa, 1.15)
	for i in 11:
		var a := TAU * i / 11.0 + _decor.randf_range(-0.16, 0.16)
		Look.add(self, "panelak", _on_ground(a, _decor.randf_range(32.0, 40.0)), PI / 2.0 - a + PI,
				_decor.randf_range(1.7, 2.5))


func _build_forest() -> void:
	for i in 150:
		var a := _decor.randf() * TAU
		var r := _decor.randf_range(17.4, 29.0) if i < 80 else _decor.randf_range(28.0, 60.0)
		var kind := "jedle" if _decor.randf() < 0.5 else "strom"
		if _taken(a, r, 1.5):
			continue
		Look.add(self, kind, _on_ground(a, r), _decor.randf() * TAU, _decor.randf_range(0.9, 1.75))


## Drobnosti u cesty: kameny, houby, keře, kytky a lampiony.
func _build_hillside() -> void:
	var kinds := ["kamen", "houba", "ker", "konopi", "houba", "konopi", "kamen"]
	for i in 420:
		var a := _decor.randf() * TAU
		var r := _decor.randf_range(2.6, 17.0)
		var kind: String = kinds[i % kinds.size()]
		var size := _decor.randf_range(0.45, 0.9) * (0.75 if kind == "konopi" else 1.0)
		if HillGeometry.path_distance(a, r) < 0.95 + 0.4 * size or _taken(a, r, 0.8) or _steep(a, r) or _near_field(a, r):
			continue
		Look.add(self, kind, _on_ground(a, r), _decor.randf() * TAU, size)
	for i in range(2, _points.size() - 1, 6):
		var p := (_points[i] + _points[i + 1]) / 2.0
		var a := atan2(p.z, p.x)
		var r := Vector2(p.x, p.z).length() + 0.8
		var post := Look.add(self, "lucerna", _on_ground(a, r), PI - a, 0.85)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff9a4a")
		lamp.light_energy = 1.3
		lamp.omni_range = 2.8
		lamp.position = Vector3(0.28, 0.95, 0)
		post.add_child(lamp)


func _steep(a: float, r: float) -> bool:
	return Ground.slope(a, r) > 0.7


func _near_field(a: float, r: float) -> bool:
	for p in _points:
		if Vector2(cos(a) * r - p.x, sin(a) * r - p.z).length() < 1.0:
			return true
	return false


## Stojí tu už stánek nebo chata?
func _taken(a: float, r: float, gap: float) -> bool:
	var p := Vector3(cos(a) * r, 0, sin(a) * r)
	for node in get_children():
		if node is Node3D and node.has_meta("big"):
			var q: Vector3 = (node as Node3D).position
			if Vector2(p.x - q.x, p.z - q.z).length() < gap + float(node.get_meta("big")):
				return true
	return false
