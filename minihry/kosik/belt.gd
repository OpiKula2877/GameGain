class_name KosikBelt
extends Node3D
## Zboží na pásu. Při ukázce jede od tunelu k tunelu, při ťukání není vidět nic a ve výsledku
## stojí celá řada vedle sebe. Poloha je jen z pohledu, takže po výpadku sedí hned.

const Logic := preload("res://minihry/kosik/logic.gd")
## Výška pásu a místo, kde věc zmizí v tunelu.
const TOP := 0.98
const EDGE := 3.45
const SPACING := 2.0
const SIZE := 1.0
const RIBS := 16
const RIB_GAP := 0.5
## Po kolika vteřinách naskakují věci ve výsledku.
const POP := 0.1

var _row: Array = []
var _items: Array[Node3D] = []
var _ribs: Array[MeshInstance3D] = []


func _init() -> void:
	for i in RIBS:
		_ribs.append(Shapes.add(self, Shapes.box(Vector3(0.05, 0.02, 1.2)), Color("2f3436"), Vector3(0, TOP, 0)))
	_roll(0.0)


## Co je právě na pásu připravené.
func kinds() -> Array:
	return _row.duplicate()


## Co je z toho vidět.
func seen() -> Array:
	var out := []
	for i in _items.size():
		if _items[i].visible:
			out.append(_row[i])
	return out


func show_state(view: Dictionary) -> void:
	if view.row != _row:
		_load(view.row)
	match view.phase:
		"ukazka":
			_ride(view.belt)
		"vstup":
			for item in _items:
				item.visible = false
		_:
			_line_up(Logic.SHOW_SECONDS - view.left if view.phase == "vysledek" else 99.0)


func _load(row: Array) -> void:
	_row = row.duplicate()
	for item in _items:
		item.queue_free()
	_items.clear()
	for kind: String in _row:
		var item := Look.add(self, "kosik_" + kind, Vector3(0, TOP, 0), 0.0, SIZE)
		item.visible = false
		_items.append(item)


func _ride(belt: float) -> void:
	_roll(belt * SPACING)
	for i in _items.size():
		var x := (belt - i - Logic.VISIBLE / 2.0) * SPACING
		_items[i].visible = absf(x) < EDGE
		# U čtečky věc poskočí, jak ji pokladní otočí kódem dolů.
		var near := maxf(0.0, 1.0 - absf(x) / 0.7)
		_items[i].position = Vector3(x, TOP + 0.16 * near, 0.05)
		_items[i].scale = Vector3.ONE * SIZE * (1.0 + 0.22 * near)
		_items[i].rotation.y = 0.0


static func line_x(i: int, length: int) -> float:
	return (i - (length - 1) / 2.0) * minf(1.15, 5.2 / (length - 1))


func _line_up(time: float) -> void:
	for i in _items.size():
		var t := clampf((time - i * POP) / 0.25, 0.0, 1.0)
		_items[i].visible = t > 0.0
		_items[i].position = Vector3(line_x(i, _items.size()), TOP + 0.35 * sin(t * PI), 0.15)
		_items[i].scale = Vector3.ONE * maxf(0.01, t) * (0.95 if _items.size() < 7 else 0.74)


func _roll(shift: float) -> void:
	for i in RIBS:
		_ribs[i].position.x = fposmod(i * RIB_GAP + shift, RIBS * RIB_GAP) - RIBS * RIB_GAP / 2.0
