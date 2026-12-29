class_name ItemPad
extends TouchControl
## Jedna věc na telefonu. Platí už dotyk a každá má vlastní prst, takže se smí ťukat oběma palci.

signal tapped(item: String)

var item := ""

var _picture: Texture2D
var _flash := 0.0


func _init(id: String) -> void:
	super()
	item = id
	custom_minimum_size = Vector2(110, 96)
	_picture = picture_of("vec_ko_" + id)


func _began(_at: Vector2) -> void:
	_flash = 1.0
	buzz(15)
	tapped.emit(item)


func _process(delta: float) -> void:
	super(delta)
	if _flash > 0.0:
		_flash = maxf(0.0, _flash - delta * 5.0)
		queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2(3, 3), size - Vector2(6, 12))
	var edge := color if enabled else Color(Ui.MUTED, 0.3)
	_plate(Rect2(r.position + Vector2(0, 7), r.size), edge.darkened(0.55), Color.TRANSPARENT, 24, 0)
	var top := Rect2(r.position + Vector2(0, 6.0 * _press), r.size)
	_plate(top, Ui.PLUM.lerp(color, 0.12 + 0.6 * _flash) if enabled else Ui.PLUM, edge, 24, 4)
	var side := minf(r.size.x, r.size.y) * 0.86
	if _picture:
		draw_texture_rect(_picture, Rect2(top.get_center() - Vector2.ONE * side / 2.0, Vector2.ONE * side), false,
				Color(1, 1, 1, 1.0 if enabled else 0.32))
