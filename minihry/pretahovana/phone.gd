extends VBoxContainer
## Dvě obří klávesy. Svítí ta, která je na řadě.

signal input(data: Dictionary)

var _title: Label
var _timer: BurnTimer
var _rope: Control
var _buttons: Array[ChunkyButton] = []
var _pos := 0.0
var _last := ""


func _init() -> void:
	add_theme_constant_override("separation", 14)
	_title = Ui.heading("", 40)
	add_child(_title)
	_timer = Ui.timer(38.0)
	add_child(Ui.center(_timer))
	_rope = Control.new()
	_rope.custom_minimum_size.y = 54
	_rope.draw.connect(_draw_rope)
	add_child(_rope)
	var row := Ui.row(12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	for side: String in ["L", "P"]:
		var b: ChunkyButton = Ui.button("Levá" if side == "L" else "Pravá", Ui.GOLD)
		b.text_size = 34
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Stisk místo puštění, ať se neztrácí rychlé klepání.
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(_pull.bind(side))
		row.add_child(b)
		_buttons.append(b)


## Druhý palec, který dopadne dřív, než se první zvedne, by tlačítko samo nepoznalo.
func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and is_visible_in_tree():
		for i in 2:
			if not _buttons[i].disabled and _buttons[i].get_global_rect().has_point(event.position):
				_pull(["L", "P"][i])


func _pull(side: String) -> void:
	# Dvakrát totéž se nepočítá, takže se ani neposílá.
	if side == _last:
		return
	_last = side
	input.emit({side = side})
	_light()


func _light() -> void:
	for i in 2:
		_buttons[i].modulate = Color(0.55, 0.5, 0.7) if ["L", "P"][i] == _last else Color.WHITE


func show_view(view: Dictionary) -> void:
	_pos = view.pos
	_rope.queue_redraw()
	if view.over:
		_title.text = "Dost!"
	elif view.ready_in > 0.0:
		_title.text = "Připravit… %d" % ceili(view.ready_in)
	else:
		_title.text = "Tahej!"
	_timer.show_time(view.left, 20.0)
	for b in _buttons:
		b.disabled = view.over or view.ready_in > 0.0


## Lano s uzlem, vlevo a vpravo stejně jako na PC.
func _draw_rope() -> void:
	var w := _rope.size.x
	var y := _rope.size.y / 2.0
	var knot := w / 2.0 + _pos / 100.0 * (w / 2.0 - 24.0)
	_rope.draw_line(Vector2(0, y), Vector2(w, y), Ui.INK, 20.0)
	_rope.draw_line(Vector2(3, y), Vector2(knot, y), Ui.PLAYER[0], 12.0)
	_rope.draw_line(Vector2(knot, y), Vector2(w - 3, y), Ui.PLAYER[1], 12.0)
	for i in int(w / 16.0):
		_rope.draw_line(Vector2(i * 16.0 + 4, y + 6), Vector2(i * 16.0 + 12, y - 6), Color(Ui.INK, 0.35), 2.0)
	_rope.draw_line(Vector2(w / 2.0, y - 24), Vector2(w / 2.0, y + 24), Ui.CREAM, 3.0)
	_rope.draw_circle(Vector2(knot, y), 21.0, Ui.INK)
	_rope.draw_circle(Vector2(knot, y), 16.0, Ui.ROSE)
