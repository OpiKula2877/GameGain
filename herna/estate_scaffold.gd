class_name EstateScaffold
extends Node3D
## Lešení na fasádě: dvě podlahy, schodišťové věže, zábradlí a lávka na střechu.

const DECK_FRONT := EstateGeometry.Z_FRONT + 0.9
const RAIL := 0.5

var _points: PackedVector3Array
var _tubes: Tubes
var _yellow: Tubes


func _init(points: PackedVector3Array) -> void:
	_points = points
	var steel := Look.world_surface("kov", 1.2, Color("a9adc4"))
	steel.metallic = 0.75
	steel.roughness = 0.55
	_tubes = Tubes.new(steel)
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color("ffbe2e")
	paint.roughness = 0.45
	_yellow = Tubes.new(paint)
	for y: float in [EstateGeometry.Y_DECK, EstateGeometry.Y_DECK2]:
		_deck(y)
	_deck_posts()
	_stair_tower(EstateGeometry.DECK_LEFT, -1.0, EstateGeometry.Y_ARCADE, EstateGeometry.Y_DECK2)
	_stair_tower(EstateGeometry.DECK_RIGHT, 1.0, EstateGeometry.Y_ARCADE, EstateGeometry.Y_ROOF)
	_flight_rails()
	_roof_landing()
	for t: Tubes in [_tubes, _yellow]:
		t.finish()
		t.set_meta("decor", "trubky")
		add_child(t)
	# Síť jen nad horním patrem u zdi, kde nic nezakrývá.
	for x: float in [-9.45, -7.7]:
		Look.add(self, "plachta", Vector3(x, EstateGeometry.Y_ROOF - 0.05, EstateGeometry.Z_WALL + 0.42), 0.0, 0.98)
	_joke()
	_work_lamps()


func _joke() -> void:
	var joke := Label3D.new()
	joke.text = "OPRAVUJEME\nOD ROKU 1987"
	joke.font = load("res://ui/pisma/Bungee-Regular.ttf")
	joke.font_size = 64
	joke.pixel_size = 0.0058
	joke.modulate = Color("fff3d6")
	joke.outline_modulate = Color("123f3a")
	joke.position = Vector3(-8.6, EstateGeometry.Y_ROOF - 0.85, EstateGeometry.Z_WALL + 0.56)
	add_child(joke)


## Pracovní světla na patrech.
func _work_lamps() -> void:
	for p: Vector3 in [Vector3(-3.4, EstateGeometry.Y_DECK2 - 0.35, -4.6), Vector3(2.4, EstateGeometry.Y_DECK2 - 0.35, -4.6),
			Vector3(-3.6, EstateGeometry.Y_ROOF - 0.2, -4.8), Vector3(2.6, EstateGeometry.Y_ROOF - 0.2, -4.8)]:
		Shapes.add(self, Shapes.box(Vector3(0.34, 0.06, 0.12)), Color("fff0c8"), p + Vector3(0, 0.12, 0), Vector3.ZERO, 2.5)
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ffd49a")
		lamp.light_energy = 1.7
		lamp.omni_range = 4.6
		lamp.position = p
		add_child(lamp)


func _deck(y: float) -> void:
	var wide := EstateGeometry.DECK_RIGHT - EstateGeometry.DECK_LEFT
	for i in 10:
		var part := Look.add(self, "leseni_podlaha",
				Vector3(EstateGeometry.DECK_LEFT + wide * (i + 0.5) / 10.0, y, DECK_FRONT - 1.89))
		part.scale.x = wide / 10.0


## Je místo x v předním pruhu dost daleko od políček ve výškách a až b?
func _between_fields(x: float, z: float, low: float, high: float) -> float:
	var best := x
	var gap := -1.0
	for k in 25:
		var t := x + 0.08 * (k / 2) * (1 if k % 2 == 0 else -1)
		var near := 9.0
		for p in _points:
			if absf(p.z - z) < 1.3 and p.y > low - 0.2 and p.y < high - 0.2:
				near = minf(near, absf(p.x - t))
		if near > 0.8:
			return t
		if near > gap:
			gap = near
			best = t
	return best


## Stojky, zábradlí a zavětrování obou podlah. Přední stojky stojí jen mezi políčky.
func _deck_posts() -> void:
	var left := EstateGeometry.DECK_LEFT
	var right := EstateGeometry.DECK_RIGHT
	var floors := [EstateGeometry.Y_DECK, EstateGeometry.Y_DECK2, EstateGeometry.Y_ROOF]
	var back := EstateGeometry.Z_WALL + 0.12
	for f in 2:
		var y: float = floors[f]
		var top: float = floors[f + 1]
		for i in 6:
			var x := lerpf(left + 0.1, right - 0.1, i / 5.0)
			_tubes.add(Vector3(x, y, back), Vector3(x, top, back), 0.032)
			if f == 0:
				var front := _between_fields(x, EstateGeometry.Z_FRONT, y, top)
				_tubes.add(Vector3(front, y, DECK_FRONT + 0.03), Vector3(front, top + 0.1, DECK_FRONT + 0.03), 0.032)
				_tubes.add(Vector3(front, top - 0.17, DECK_FRONT + 0.03), Vector3(x, top - 0.17, back), 0.028)
			else:
				_tubes.add(Vector3(x, top - 0.2, back), Vector3(x, top + 0.45, back), 0.032)
		_tubes.add(Vector3(left, top - 0.17, back), Vector3(right, top - 0.17, back), 0.03)
		for i in 5:
			var a := lerpf(left + 0.1, right - 0.1, i / 5.0)
			var b := lerpf(left + 0.1, right - 0.1, (i + 1) / 5.0)
			_tubes.add(Vector3(a if i % 2 == 0 else b, y, back + 0.05), Vector3(b if i % 2 == 0 else a, top - 0.17, back + 0.05), 0.022)


## Rohové stojky schodišťové věže a její zavětrování.
func _stair_tower(inner: float, side: float, bottom: float, top: float) -> void:
	var outer := inner + side * (EstateGeometry.FLIGHT + 1.75)
	var back := EstateGeometry.Z_WALL + 0.35
	var front := EstateGeometry.Z_FRONT + 0.82
	var near := _between_fields(inner + side * 0.25, EstateGeometry.Z_FRONT, bottom, top)
	var middle := _between_fields(inner + side * 2.3, EstateGeometry.Z_FRONT, bottom, top)
	for x: float in [near, middle, outer]:
		_tubes.add(Vector3(x, bottom, back), Vector3(x, top + RAIL, back), 0.036)
		_tubes.add(Vector3(x, bottom, front), Vector3(x, top - 0.9 if x != outer else top + RAIL, front), 0.036)
	var y := bottom + 1.1
	while y < top + 0.2:
		_tubes.add(Vector3(near, y, back), Vector3(outer, y, back), 0.026)
		_tubes.add(Vector3(outer, y, back), Vector3(outer, y, front), 0.026)
		_tubes.add(Vector3(outer, y, front if int(y * 10) % 2 == 0 else back),
				Vector3(outer, y + 1.1, back if int(y * 10) % 2 == 0 else front), 0.022)
		y += 1.1


## Schodnice, zábradlí a podpěry šikmých ramen. Zábradlí je jen na straně od diváka,
## vpředu by zakrývalo políčka.
func _flight_rails() -> void:
	var s := EstateGeometry.section_start("leseni")
	var end := EstateGeometry.section_start("strecha")
	var side := EstatePath.FLIGHT_WIDTH / 2.0
	var before: Array = []
	var count := 0
	while s <= end:
		var now: Array = []
		if not EstatePath.on_deck(s):
			for k: float in [-side, side]:
				var p := EstateGeometry.at(s)
				now.append(EstatePath._edge(s, k, p.y))
			if not before.is_empty():
				for k in 2:
					var beam := Vector3(0, -0.13, 0)
					_tubes.add(before[k] + beam, now[k] + beam, 0.05)
					if _behind(s, now[k]):
						_yellow.add(before[k] + Vector3(0, RAIL, 0), now[k] + Vector3(0, RAIL, 0), 0.026)
			for k in 2:
				if _behind(s, now[k]) and (count % 3 == 0 or before.is_empty()):
					_tubes.add(now[k] + Vector3(0, -0.15, 0), now[k] + Vector3(0, RAIL, 0), 0.024)
			if count % 3 == 0 and _far_from_fields(s):
				# První rameno stojí na zemi, stojky tam sahají až dolů.
				if now[0].y < EstateGeometry.Y_DECK and now[0].x > EstateGeometry.DECK_RIGHT + 0.3:
					for k in 2:
						_tubes.add(Vector3(now[k].x, EstateGeometry.Y_ARCADE, now[k].z), now[k], 0.03)
		before = now
		s += 0.3
		count += 1


func _behind(s: float, edge: Vector3) -> bool:
	return edge.z < EstateGeometry.at(s).z - 0.2


func _far_from_fields(s: float) -> bool:
	var p := EstateGeometry.at(s)
	for q in _points:
		if p.distance_to(q) < 0.75:
			return false
	return true


## Lávka z lešení přes atiku na střechu.
func _roof_landing() -> void:
	var y := EstateGeometry.Y_ROOF
	for i in 3:
		var part := Look.add(self, "leseni_podlaha", Vector3(3.9 - i, y - 0.02, -6.1))
		part.scale.z = 0.42
	for x: float in [1.45, 4.35]:
		_tubes.add(Vector3(x, EstateGeometry.Y_DECK2, -5.35), Vector3(x, y + RAIL, -5.35), 0.034)
