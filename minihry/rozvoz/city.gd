class_name RozvozCity
extends Node3D
## Staré město kolem trasy: dlážděná ulice, chodníky, činžáky po obou stranách, lampy a překážky.

## Model domu, šířka a hloubka.
const HOUSES := [["rozvoz_dum_a", 5.7, 3.2], ["rozvoz_dum_b", 4.7, 3.2], ["rozvoz_dum_c", 6.5, 3.2]]
const CURB := 0.14
const GATE := 1.4
## Dál se nic nekreslí, za rohem to stejně není vidět.
const SIGHT := 85.0
const CAR_SIZE := 1.28
const CAR_COLORS := [Color("d8433a"), Color("3f7fd6"), Color("f0c23c"), Color("e9e4da"), Color("7a4fc4")]

var gates: Array[Label3D] = []
var _route: RozvozRoute
## Místa už postavených domů: [střed, směr podél ulice, šířka, hloubka].
var _taken: Array = []
var _shop := false
var _random := RandomNumberGenerator.new()


func _init(route: RozvozRoute, cars: Array, holes: Array) -> void:
	_route = route
	_random.seed = 11
	_street()
	for side: float in [-1.0, 1.0]:
		_houses(side)
	_lamps()
	for c: Dictionary in cars:
		_park(c)
	for h: Dictionary in holes:
		var hole := Look.add(self, "rozvoz_vymol", place(h.s, h.side, 0.02), h.s)
		Look.add(hole, "rozvoz_kuzel", Vector3(0.1, -0.12, -0.05), 0.4, 1.05).rotation.z = 0.16
		_far(hole)
	for spot: float in [route.half, route.length]:
		_gate(spot + 9.0)
		_line(spot)


## Místo na ulici ve scéně.
func place(along: float, side := 0.0, height := 0.0) -> Vector3:
	var p := _route.at(along, side)
	return Vector3(p.x, height, p.y)


## Natočení věci, která kouká ve směru jízdy.
func forward(along: float) -> float:
	return PI - _route.angle(along)


# --- Ulice ---

func _street() -> void:
	var from := -24.0
	var to := _route.length + 40.0
	var middle := Vector3.ZERO
	var low := place(from)
	var high := low
	for s in range(int(from), int(to), 10):
		low = low.min(place(s))
		high = high.max(place(s))
	middle = (low + high) / 2.0
	var ground := Look.plate(self, "asfalt", Vector2(high.x - low.x + 120.0, high.z - low.z + 120.0), 0.25, Color(0.38, 0.33, 0.52))
	ground.position = middle + Vector3(0, -0.06, 0)
	_ribbon(-RozvozRoute.ROAD, RozvozRoute.ROAD, 0.0, "dlazba", 0.42, Color(0.62, 0.58, 0.80), from, to)
	var outside := RozvozRoute.WALL + 1.4
	for side: float in [-1.0, 1.0]:
		var a := RozvozRoute.ROAD * side
		var b := outside * side
		_ribbon(minf(a, b), maxf(a, b), CURB, "beton", 0.5, Color(0.96, 0.84, 0.80), from, to)
		_ribbon(a - 0.09, a + 0.09, CURB + 0.01, "beton", 1.0, Color(1.25, 1.2, 1.15), from, to)
		_edge(a - 0.09 * side, from, to)
	for i in int(_route.length / 3.2):
		var dash := Look.plate(self, "beton", Vector2(0.16, 1.5), 0.6, Color(1.3, 1.2, 0.95))
		dash.position = place(i * 3.2, 0.0, 0.012)
		dash.rotation.y = forward(i * 3.2)
		dash.visibility_range_end = 45.0


func _ribbon(left: float, right: float, height: float, texture: String, repeat: float, tint: Color, from: float, to: float) -> void:
	_strip(func(s: float) -> Array: return [place(s, left, height), place(s, right, height)], Vector3.UP,
			Look.world_surface(texture, repeat, tint), from, to)


## Svislá hrana obrubníku.
func _edge(side: float, from: float, to: float) -> void:
	var paint := Look.world_surface("beton", 1.0, Color(0.72, 0.66, 0.74))
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_strip(func(s: float) -> Array: return [place(s, side, 0.0), place(s, side, CURB + 0.01)], Vector3.ZERO, paint, from, to)


## Pás trojúhelníků podél ulice, po kusech, aby se kreslily jen ty blízké.
func _strip(edges: Callable, up: Vector3, paint: Material, from: float, to: float) -> void:
	var s := from
	while s < to:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		var end := minf(s + 40.0, to)
		var last: Array = edges.call(s)
		while s < end - 0.01:
			s = minf(s + (1.0 if _route.bend(s) != 0.0 or _route.bend(s + 1.0) != 0.0 else 4.0), end)
			var next: Array = edges.call(s)
			var normal: Vector3 = up if up != Vector3.ZERO else (next[0] - last[0]).cross(Vector3.UP).normalized()
			for corner: Vector3 in [last[0], next[0], last[1], last[1], next[0], next[1]]:
				tool.set_normal(normal)
				tool.add_vertex(corner)
			last = next
		var node := MeshInstance3D.new()
		node.mesh = tool.commit()
		node.material_override = paint
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


# --- Domy ---

func _houses(side: float) -> void:
	var s := -18.0
	var last := -1
	while s < _route.length + 34.0:
		var pick := (last + 1 + _random.randi() % 2) % HOUSES.size()
		var width: float = HOUSES[pick][1]
		var middle := s + width / 2.0
		if not _build_house(pick, middle, side):
			s += 1.0
			continue
		last = pick
		s += width * _stretch(middle, side) + 0.05


## O kolik delší kus osy zabere dům na vnější straně zatáčky.
func _stretch(along: float, side: float) -> float:
	return 1.0 / maxf(0.3, 1.0 - side * RozvozRoute.WALL * _route.bend(along))


func _build_house(pick: int, along: float, side: float) -> bool:
	var spec: Array = HOUSES[pick]
	var turned := _route.angle(along)
	var ahead := RozvozRoute.way(turned)
	var out := Vector2(cos(turned), sin(turned)) * side
	var front := _route.at(along, side * (RozvozRoute.WALL + 0.35))
	var box := [front + out * spec[2] / 2.0, ahead, spec[1], spec[2]]
	for corner in _corners(box):
		for i in range(-12, 13):
			if corner.distance_to(_route.at(along + i * 1.5)) < RozvozRoute.WALL + 0.05:
				return false
	for other: Array in _taken:
		if box[0].distance_to(other[0]) < 8.0 and _overlap(box, other):
			return false
	_taken.append(box)
	var house := Look.add(self, spec[0], Vector3(front.x, CURB, front.y), atan2(-out.x, -out.y))
	if pick == 0 and along > 4.0 and not _shop:
		_shop = true
		_pizzeria(house)
	_far(Look.shadowless(house))
	return true


func _pizzeria(house: Node3D) -> void:
	var sign := Label3D.new()
	sign.text = "PIZZA"
	sign.font = load("res://ui/pisma/Bungee-Regular.ttf")
	sign.font_size = 160
	sign.pixel_size = 0.005
	sign.modulate = Color("ff5a4a")
	sign.outline_modulate = Ui.NIGHT
	sign.outline_size = 40
	sign.position = Vector3(-1.2, 2.95, 0.3)
	house.add_child(sign)


static func _corners(box: Array) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var across := Vector2(-box[1].y, box[1].x)
	for x: float in [-0.5, 0.0, 0.5]:
		for y: float in [-0.5, 0.0, 0.5]:
			out.append(box[0] + box[1] * box[2] * x + across * box[3] * y)
	return out


static func _overlap(a: Array, b: Array) -> bool:
	for pair: Array in [[a, b], [b, a]]:
		var into: Array = pair[1]
		var across := Vector2(-into[1].y, into[1].x)
		for corner in _corners(pair[0]):
			var off: Vector2 = corner - into[0]
			if absf(off.dot(into[1])) < into[2] / 2.0 - 0.15 and absf(off.dot(across)) < into[3] / 2.0 - 0.05:
				return true
	return false


# --- Vybavení ---

func _lamps() -> void:
	var side := 1.0
	var s := 5.0
	while s < _route.length + 12.0:
		side = -side
		# Lampa se naklání nad silnici.
		var turned := _route.angle(s)
		var into := Vector2(cos(turned), sin(turned)) * -side
		var post := Look.add(self, "lampa", place(s, side * 4.35, CURB), atan2(into.x, into.y), 1.65)
		_far(Look.shadowless(post))
		var light := OmniLight3D.new()
		light.position = place(s, side * 3.0, 3.3)
		light.light_color = Color("ffc070")
		light.light_energy = 2.6
		light.omni_range = 9.5
		light.light_specular = 0.4
		light.distance_fade_enabled = true
		light.distance_fade_begin = 45.0
		light.distance_fade_length = 12.0
		add_child(light)
		if _random.randf() < 0.5:
			var thing: String = ["popelnice", "pytle", "ker", "kvetinac"][_random.randi() % 4]
			_far(Look.add(self, thing, place(s + 5.0, side * 4.45, CURB), _random.randf() * TAU, 0.9))
		s += 13.0


func _park(c: Dictionary) -> void:
	var car := Look.add(self, "auto", place(c.s, c.side, 0.0), forward(c.s) + (0.0 if c.side > 0.0 else PI), CAR_SIZE)
	Look.tint(car, "lak_auto", CAR_COLORS[int(c.s) % CAR_COLORS.size()])
	_far(car)


func _gate(along: float) -> void:
	var gate := Look.add(self, "rozvoz_brana", place(along), forward(along))
	# Vyšší, aby pod ní projela i kamera.
	gate.scale.y = GATE
	Look.paint(gate, Color("2c1a55"))
	_far(gate)
	# Čte se zezadu, ve směru jízdy.
	var sign := Label3D.new()
	sign.font = load("res://ui/pisma/Bungee-Regular.ttf")
	sign.font_size = 160
	sign.pixel_size = 0.0045
	sign.outline_size = 24
	sign.outline_modulate = Ui.NIGHT
	sign.position = Vector3(0, 3.9, -0.16)
	sign.scale.y = 1.0 / GATE * 1.15
	sign.rotation.y = PI
	gate.add_child(sign)
	gates.append(sign)
	var glow := OmniLight3D.new()
	glow.position = place(along - 0.5, 0.0, 3.0)
	glow.light_color = Color("ffd27a")
	glow.light_energy = 3.0
	glow.omni_range = 9.0
	add_child(glow)


## Šachovnice přes ulici, kde se přijíždí na adresu.
func _line(along: float) -> void:
	for i in 12:
		for row in 2:
			var tile := Look.plate(self, "beton", Vector2(0.55, 0.55), 0.6, Color(1.3, 1.25, 1.1) if (i + row) % 2 == 0 else Color(0.22, 0.16, 0.34))
			tile.position = place(along + row * 0.55, (i - 5.5) * 0.55, 0.014)
			tile.rotation.y = forward(along)
			tile.visibility_range_end = 60.0


func _far(node: Node3D) -> void:
	for m: GeometryInstance3D in node.find_children("*", "GeometryInstance3D", true, false):
		m.visibility_range_end = SIGHT
