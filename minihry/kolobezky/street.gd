class_name KolobezkyStreet
extends Node3D
## Jedna ulice. Jezdec stojí na místě a ulice pod ním ujíždí, takže jsou oba pořád vidět stejně velcí.
## Domy a lampy se po PERIOD metrech opakují, překážky leží tam, kde je má logika.

const Logic := preload("res://minihry/kolobezky/logic.gd")

const LANE := 1.3
const ROAD := LANE * 3.0
const HOUSE := 6.05
const PERIOD := HOUSE * 4.0
## Jak daleko dopředu a dozadu se staví.
const AHEAD := 78.0
const BEHIND := 5.0
const MODELS := {popelnice = "popelnice", kanal = "kolobezky_kanal", pes = "kolobezky_pes", plechovka = "kolobezky_plechovka"}
const SIZES := {popelnice = 1.35, kanal = 1.05, pes = 1.15, plechovka = 1.25}
const SIGNS: Array = [["BAR", Color("ff3d8b")], ["HERNA", Color("38e8ff")], ["KEBAB", Color("ffb02e")], ["PIVO", Color("7dff6a")]]
const PAINTS: Array[Color] = [Color("5a63a8"), Color("b0567c"), Color("3f8a92"), Color("9a5fa8")]

## Na které straně ulice stojí domy, −1 vlevo, 1 vpravo. Na druhé straně je potok.
var side: float
var player: int

## Díly, které se posouvají a po PERIOD metrech vracejí.
var _loop: Node3D
var _items := {}
var _age := 0.0


func _init(which: int) -> void:
	player = which
	side = -1.0 if which == 0 else 1.0
	_loop = Node3D.new()
	add_child(_loop)
	var length := AHEAD + BEHIND + PERIOD
	var middle := BEHIND - length / 2.0
	_strip("asfalt", Vector3(ROAD + 0.1, 0.1, length), Vector3(0, -0.05, middle), 0.42, Color(0.62, 0.55, 0.86), 0.34)
	_strip("dlazba", Vector3(1.9, 0.26, length), Vector3(side * (ROAD / 2.0 + 0.95), 0.0, middle), 0.6, Color(0.60, 0.50, 0.74), 0.7)
	_strip("cihly", Vector3(0.42, 1.5, length), Vector3(-side * (ROAD / 2.0 + 0.24), -0.33, middle), 0.9, Color(0.62, 0.52, 0.80), 0.8)
	_strip("beton", Vector3(0.52, 0.1, length), Vector3(-side * (ROAD / 2.0 + 0.24), 0.46, middle), 0.5, Color(0.80, 0.70, 0.92), 0.7)
	_paint_lanes()
	_build_houses()


## Dlouhý kvádr s texturou, která jede s ním.
func _strip(texture: String, size: Vector3, at: Vector3, repeat: float, tint: Color, rough: float) -> void:
	var node := Shapes.add(_loop, Shapes.box(size), Color.WHITE, at)
	var paint := Look.world_surface(texture, repeat, tint)
	# Textura se musí po PERIOD metrech potkat sama se sebou, jinak by cuklo.
	paint.uv1_scale = Vector3(repeat, repeat, roundf(repeat * PERIOD) / PERIOD)
	paint.uv1_world_triplanar = false
	paint.roughness = rough
	if rough < 0.5:
		# Mokrý asfalt, odráží neony.
		paint.roughness_texture = null
		paint.metallic_specular = 0.7
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _paint_lanes() -> void:
	var step := PERIOD / 8.0
	var dash := Shapes.box(Vector3(0.09, 0.012, step * 0.52))
	var count := int((AHEAD + BEHIND + PERIOD) / step)
	var lines := MultiMesh.new()
	lines.transform_format = MultiMesh.TRANSFORM_3D
	lines.mesh = dash
	lines.instance_count = count * 2
	for i in count:
		for k in 2:
			lines.set_instance_transform(i * 2 + k, Transform3D(Basis.IDENTITY, Vector3((k - 0.5) * LANE, 0.005, BEHIND - i * step)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = lines
	node.material_override = Shapes.material(Color("cfc4ea"), 0.25)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_loop.add_child(node)


func _build_houses() -> void:
	var front := side * (ROAD / 2.0 + 1.9)
	var copies := ceili((AHEAD + BEHIND + PERIOD) / HOUSE)
	for i in copies:
		var kind := i % 4
		var z := BEHIND - HOUSE * (i + 0.5)
		var house := Look.add(_loop, "kolobezky_dum_a" if kind % 2 == 0 else "kolobezky_dum_b", Vector3(front, 0, z), -side * PI / 2.0)
		Look.tint(house, "omitka_fasada", PAINTS[(kind + player) % 4])
		_add_sign(SIGNS[(kind + player * 2) % 4], Vector3(front - side * 0.62, 4.75 if kind % 2 == 0 else 5.0, z + 2.6), i < 6)
		if i % 2 == 0:
			Look.add(_loop, "lampa", Vector3(side * (ROAD / 2.0 + 0.32), 0.1, z - 2.9), side * PI / 2.0, 1.45)
			if i < 8:
				var light := OmniLight3D.new()
				light.position = Vector3(side * (ROAD / 2.0 - 0.6), 2.7, z - 2.9)
				light.light_color = Color("ffb06a")
				light.light_energy = 2.2
				light.omni_range = 5.5
				_loop.add_child(light)


## Neonový vývěsní štít, čitelný proti směru jízdy.
func _add_sign(spec: Array, at: Vector3, lit: bool) -> void:
	var text: String = spec[0]
	var tall := text.length() * 0.44 + 0.36
	Shapes.add(_loop, Shapes.box(Vector3(0.78, tall, 0.16)), Color("120c26"), at)
	Shapes.add(_loop, Shapes.box(Vector3(0.86, tall + 0.08, 0.1)), spec[1], at, Vector3.ZERO, 1.6)
	var label := Label3D.new()
	label.font = Ui.sign_font()
	label.text = "\n".join(text.split(""))
	label.font_size = 96
	label.pixel_size = 0.0044
	label.line_spacing = -26.0
	label.outline_size = 0
	label.modulate = (spec[1] as Color).lightened(0.35) * 1.5
	label.position = at + Vector3(0, 0, 0.09)
	_loop.add_child(label)
	if lit:
		var light := OmniLight3D.new()
		light.position = at + Vector3(-side * 0.9, -0.8, 0.6)
		light.light_color = spec[1]
		light.light_energy = 2.4
		light.omni_range = 6.0
		_loop.add_child(light)


static func lane_x(lane: float) -> float:
	return (lane - 1.0) * LANE


## Místo ulice, kde právě stojí překážka řady row.
func place(at: float, lane: int, pos: float) -> Vector3:
	return Vector3(lane_x(lane), 0, pos - at)


func show_road(view: Dictionary, delta: float) -> void:
	_age += delta
	var pos: float = view.pos[player]
	_loop.position.z = fposmod(pos, PERIOD)
	var seen := {}
	for i: int in view.rows.size():
		var row: Dictionary = view.rows[i]
		if row.at < pos - BEHIND or row.at > pos + AHEAD:
			continue
		for lane in 3:
			var kind: String = row.lanes[lane]
			if kind == "" or (kind == "plechovka" and view.taken[player].has(i)):
				continue
			var key := i * 3 + lane
			seen[key] = true
			if not _items.has(key):
				_items[key] = _new_item(kind, key)
			_place_item(_items[key], kind, place(row.at, lane, pos), key)
	for key: int in _items.keys():
		if not seen.has(key):
			_items[key].queue_free()
			_items.erase(key)


func _new_item(kind: String, key: int) -> Node3D:
	var item := Look.add(self, MODELS[kind], Vector3.ZERO, 0.0, SIZES[kind])
	if kind == "pes" and key % 2 == 0:
		item.rotation.y = 0.35
	elif kind == "popelnice":
		# Zelená by v noci zanikla a zrovna popelnice má být vidět zdaleka.
		Look.tint(item, "guma_popelnice", Color("ffc21f"), 0.22)
		Look.tint(item, "guma_viko_zelene", Color("e8542a"), 0.2)
		item.rotation.y = (key * 7 % 5 - 2) * 0.12
	elif kind == "kanal":
		var steam := Look.smoke(0.5, 10, 1.3, Color(0.5, 1.0, 0.4, 0.4))
		steam.position.y = 0.1
		item.add_child(steam)
	return item


func _place_item(item: Node3D, kind: String, at: Vector3, key: int) -> void:
	if item.has_meta("hozena"):
		return
	item.position = at
	match kind:
		"plechovka":
			item.position.y = 0.32 + 0.12 * sin(_age * 4.0 + key)
			item.rotation.y = _age * 2.6 + key
		"pes":
			item.position.y = absf(sin(_age * 7.0 + key)) * 0.05


## Popelnice, do které jezdec vletěl, odletí. Pes i kanál zůstanou, kde jsou.
func smash(view: Dictionary) -> void:
	var pos: float = view.pos[player]
	for key: int in _items:
		var row: Dictionary = view.rows[key / 3]
		var item: Node3D = _items[key]
		if key % 3 != view.lane[player] or absf(row.at - pos) > 1.2 or row.lanes[key % 3] != "popelnice":
			continue
		item.set_meta("hozena", true)
		var t := create_tween().set_parallel()
		t.tween_property(item, "position", item.position + Vector3(-side * 0.4, 0, -3.4), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		t.tween_property(item, "rotation", Vector3(-PI / 2.0, item.rotation.y + 2.2, 0), 0.7)
		t.tween_property(item, "position:y", 1.3, 0.3).set_ease(Tween.EASE_OUT)
		t.tween_property(item, "position:y", 0.35, 0.35).set_delay(0.3).set_ease(Tween.EASE_IN)
		t.chain().tween_property(item, "scale", Vector3.ONE * 0.01, 0.3)
