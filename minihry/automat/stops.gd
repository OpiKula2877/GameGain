class_name SlotStops
extends TouchControl
## Tři okénka na telefonu: co už stojí a co se ještě točí. Jen ukazuje, prsty nechává být.

const PICTURES := ["vec_kapr", "vec_houba", "vec_konopi", "vec_krava", "vec_zuby", "vec_koruna"]

var stopped: Array = [-1, -1, -1]:
	set(value):
		if stopped != value:
			stopped = value.duplicate()
			queue_redraw()

## Obrázky musí někdo držet, jinak zmizí dřív, než se vykreslí.
var _pictures: Array[Texture2D] = []


func _init() -> void:
	super()
	for name: String in PICTURES:
		_pictures.append(picture_of(name))
	custom_minimum_size = Vector2(300, 118)
	size_flags_vertical = Control.SIZE_FILL


func _accepts(_at: Vector2) -> bool:
	return false


func _draw() -> void:
	var side := minf(size.y, (size.x - 24.0) / 3.0)
	var next := stopped.find(-1)
	for i in 3:
		var middle := Vector2(size.x / 2.0 + (i - 1) * (side + 12.0), size.y / 2.0)
		var box := Rect2(middle - Vector2.ONE * side / 2.0, Vector2.ONE * side)
		_plate(box, Ui.CREAM if stopped[i] >= 0 else Ui.PLUM, Ui.GOLD if i == next else Color(color, 0.5), 18, 5 if i == next else 3)
		if stopped[i] >= 0:
			draw_texture_rect(_pictures[stopped[i]], box.grow(-8.0), false)
		else:
			for k in 3:
				_arrow(middle + Vector2(0, (k - 1) * side * 0.24), PI / 2.0, side * 0.12, Color(Ui.CREAM, 0.75 if i == next else 0.25))
