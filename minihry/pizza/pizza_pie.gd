class_name PizzaPie
extends Node3D
## Pizza s přísadami dokola. Přísady dosedají jedna po druhé.

const SURFACE := 0.17
## Větší model se zmenší na tuhle velikost.
const PIECE := 0.72

## Druh přísady -> kousky na pizze.
var pieces := {}

var _base: Node3D


func _init() -> void:
	_base = Look.add(self, "pizza_testo")


## Každá přísada count× dokola v kruhu o daném poloměru.
func lay(kinds: Array, count: int, radius: float, size := 1.0) -> void:
	clear()
	_paint_soot(_base, null)
	var n := kinds.size() * count
	for i in n:
		var kind: String = kinds[i % kinds.size()]
		var angle := TAU * i / n - PI / 2.0 + (PI / n if n % 2 == 0 else 0.0)
		var at := Vector3(cos(angle), 0, -sin(angle)) * (radius if n > 1 else 0.0) + Vector3(0, SURFACE, 0)
		var piece := thing(kind, PIECE * size)
		piece.position = at
		piece.rotation.y = sin(i * 2.4) * 0.35
		add_child(piece)
		if not pieces.has(kind):
			pieces[kind] = []
		pieces[kind].append(piece)


func clear() -> void:
	for list: Array in pieces.values():
		for piece: Node3D in list:
			piece.queue_free()
	pieces.clear()


## Kousky vyskočí z ničeho, každý chvíli po předchozím.
func sprinkle(gap := 0.05) -> void:
	var wait := 0.0
	for list: Array in pieces.values():
		for piece: Node3D in list:
			var full := piece.scale
			var y := piece.position.y
			piece.scale = full * 0.01
			piece.position.y = y + 1.4
			var t := create_tween()
			t.tween_interval(wait)
			t.tween_property(piece, "scale", full, 0.12)
			t.parallel().tween_property(piece, "position:y", y, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			wait += gap


## Spálená na uhel. Těsto se očistí až s další pizzou.
func char_it() -> void:
	var soot := _soot()
	_paint_soot(_base, soot)
	for list: Array in pieces.values():
		for piece: Node3D in list:
			_paint_soot(piece, soot)


func _paint_soot(node: Node3D, soot: Material) -> void:
	for m: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		m.material_overlay = soot


static func _soot() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.04, 0.03, 0.03, 0.93)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	return m


## Model přísady zmenšený na danou velikost, stojí na zemi uprostřed.
static func thing(kind: String, size: float) -> Node3D:
	var out := Node3D.new()
	var path := "pizza_" + kind
	if not ResourceLoader.exists("res://assets/modely/%s.glb" % path):
		path = {"petarda": "petardy_svazek", "bota": "petardy_bota"}.get(kind, kind)
	var model := Look.model(path)
	var bounds := AABB()
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var box := m.transform * m.get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var k := size / maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	model.scale = Vector3.ONE * k
	model.position = -Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * k
	out.add_child(model)
	return out
