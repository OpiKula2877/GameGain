extends PcScreen

var _title: Label
var _field: Control
var _pos := 0.0


func _init() -> void:
	super(1160.0, 0.6)
	_title = Ui.label("", 60, Ui.GOLD)
	column.add_child(_title)
	_field = Control.new()
	_field.custom_minimum_size.y = 360
	_field.draw.connect(_draw_field)
	column.add_child(_field)


func show_view(view: Dictionary) -> void:
	_pos = lerpf(_pos, view.pos, 0.25)
	if view.over:
		_title.text = "A je tam!"
	else:
		_title.text = "Připravit…" if view.ready_in > 0.0 else str(ceili(view.left))
	_field.queue_redraw()


func _draw_field() -> void:
	var w := _field.size.x
	var mid := w / 2.0
	var y := 170.0
	var shift := _pos / 100.0 * 190.0
	_field.draw_rect(Rect2(0, 250, w, 90), Color("4d7a42"))
	_field.draw_set_transform(Vector2(mid, 262), 0.0, Vector2(1.0, 0.18))
	_field.draw_circle(Vector2.ZERO, 175, Color("6b4a2f"))
	_field.draw_set_transform(Vector2.ZERO)
	_field.draw_line(Vector2(mid - 400 + shift, y), Vector2(mid + 400 + shift, y), Color("d8bd8c"), 12.0, true)
	_field.draw_rect(Rect2(mid + shift - 9, y - 30, 18, 60), Ui.ROSE)
	_field.draw_dashed_line(Vector2(mid, 60), Vector2(mid, 250), Color(Ui.CREAM, 0.5), 4.0, 12.0)
	for p in 2:
		var side := -1.0 if p == 0 else 1.0
		for k in 2:
			var x := mid + side * (330 + k * 90) + shift
			var lean := side * 22.0
			_field.draw_line(Vector2(x, y + 5), Vector2(x + lean, 255), Ui.PLAYER[p], 26.0, true)
			_field.draw_circle(Vector2(x - side * 4, y - 40), 26, Ui.PLAYER[p].lightened(0.25))
			_field.draw_line(Vector2(x, y - 14), Vector2(x - side * 34, y), Ui.PLAYER[p], 14.0, true)
