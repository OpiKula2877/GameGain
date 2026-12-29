class_name MushroomPatch
extends TouchControl
## Jedno místo na pasece. Každé si drží vlastní prst, takže se dá sbírat oběma palci.

signal picked

## "" je prázdno, jinak "hrib" nebo "muchomurka".
var kind := "":
	set(value):
		if kind != value:
			kind = value
			_texture = picture_of("vec_" + value) if value != "" else null
			queue_redraw()
## Jak moc houba kouká ven, 0 až 1.
var up := 0.0:
	set(value):
		if up != value:
			up = value
			queue_redraw()

var _texture: Texture2D


func _began(_at: Vector2) -> void:
	if kind != "":
		buzz(25)
	picked.emit()


func _draw() -> void:
	_plate(Rect2(Vector2.ZERO, size).grow(-3), Ui.PLUM.lightened(0.08) if is_held() else Ui.PLUM, Color(Ui.LEAF, 0.35), 22, 2)
	var middle := size / 2.0
	draw_set_transform(middle + Vector2(0, size.y * 0.27), 0.0, Vector2(1.0, 0.36))
	draw_circle(Vector2.ZERO, size.x * 0.34, Color(0, 0, 0, 0.35), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)
	if _texture and up > 0.0:
		var side := minf(size.x, size.y) * 0.92
		draw_texture_rect(_texture, Rect2(middle + Vector2(-side / 2.0, size.y * 0.3 - side * up), Vector2(side, side * up)), false)
