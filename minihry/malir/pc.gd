extends PcScreen

const SIDE := 520.0
const TWISTS := {"": "", "jeden_tah": "Jedním tahem", "otocene": "Vzhůru nohama",
		"mizejici": "Mizející inkoust"}

var _title: Label
var _canvas: Control
var _twist: Label
var _guesses: Label
var _view := {}


func _init() -> void:
	super(1100.0, 0.85)
	column.add_theme_constant_override("separation", 12)
	_title = Ui.label("", 44, Ui.GOLD)
	column.add_child(_title)
	var row := Ui.row(30)
	column.add_child(row)
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(SIDE, SIDE)
	_canvas.draw.connect(_draw_canvas)
	row.add_child(_canvas)
	var side := Ui.column()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(side)
	_twist = Ui.label("", 30, Ui.ROSE)
	side.add_child(_twist)
	side.add_child(Ui.label("Tipy věštce", 24, Ui.MUTED))
	_guesses = Ui.label("", 32)
	side.add_child(_guesses)


func show_view(view: Dictionary) -> void:
	_view = view
	if view.has("success"):
		_title.text = "%s: %s" % ["Uhodnuto" if view.success else "Mělo to být", view.word]
	elif view.phase == "vyber":
		_title.text = "Malíř vybírá námět… %d" % ceili(view.left)
	else:
		_title.text = "Co to je? %d" % ceili(view.left)
	_twist.text = TWISTS[view.twist]
	_guesses.text = "\n".join(view.guesses)
	_canvas.queue_redraw()


func _draw_canvas() -> void:
	_canvas.draw_style_box(Ui.box(Ui.CREAM, 16), Rect2(0, 0, SIDE, SIDE))
	if _view.is_empty():
		return
	var flip: bool = _view.twist == "otocene" and not _view.has("success")
	var t := Transform2D(PI if flip else 0.0, Vector2(SIDE, SIDE) if flip else Vector2.ZERO) \
			* Transform2D.IDENTITY.scaled(Vector2(SIDE, SIDE))
	for s: PackedVector2Array in _view.strokes:
		if s.size() == 1:
			_canvas.draw_circle(t * s[0], 5.0, Ui.NIGHT)
		else:
			_canvas.draw_polyline(t * s, Ui.NIGHT, 8.0, true)
