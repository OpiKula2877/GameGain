extends VBoxContainer

signal input(data: Dictionary)

const TWISTS := {"": "", "jeden_tah": "Jen jedním tahem! Nezvedej prst.",
		"otocene": "Na PC je to vzhůru nohama.", "mizejici": "Čáry na PC po chvíli mizí."}

var _view := {}
var _built := ""
var _returned := false
var _title: Label
var _guess: LineEdit
var _canvas: Control
var _strokes: Array[PackedVector2Array] = []
var _batch: Array = []
var _starts := false
var _drawing := false
var _send_in := 0.0


func _init() -> void:
	add_theme_constant_override("separation", 12)


func show_view(view: Dictionary) -> void:
	_view = view
	var want: String = "konec" if view.has("success") else view.role + view.phase
	if want != _built:
		# Po pauze nebo výpadku začíná telefon s prázdným plátnem.
		_returned = _built == ""
		_built = want
		_build()
	if _title:
		_title.text = _headline()


func _headline() -> String:
	if _view.has("success"):
		return "Uhodnuto!" if _view.success else "Bylo to: %s" % _view.word
	if _view.phase == "vyber":
		return "Vyber slovo (%d)" % ceili(_view.left) if _view.role == "malir" else "Malíř si vybírá…"
	if _view.role == "malir":
		return "%s (%d)" % [_view.word, ceili(_view.left)]
	return "Co to má být? (%d)" % ceili(_view.left)


func _build() -> void:
	Ui.clear(self)
	_title = Ui.label("", 32, Ui.GOLD)
	add_child(_title)
	match _built:
		"malirvyber":
			for i in 3:
				var b := Ui.button(_view.words[i], Ui.LEAF, 110)
				b.pressed.connect(func(): input.emit({word = i}))
				add_child(b)
		"malirkresleni":
			_build_canvas()
		"vestecvyber":
			add_child(Ui.label("Připrav si fantazii. Bude potřeba.", 24, Ui.MUTED))
		"vesteckresleni":
			_build_guess()


func _build_canvas() -> void:
	if TWISTS[_view.twist] != "":
		add_child(Ui.label(TWISTS[_view.twist], 20, Ui.ROSE))
	_canvas = Control.new()
	_canvas.custom_minimum_size = Vector2(365, 365)
	_canvas.clip_contents = true
	_canvas.draw.connect(_draw_canvas)
	_canvas.gui_input.connect(_on_canvas)
	add_child(_canvas)
	if _view.twist != "jeden_tah":
		var clear := Ui.button("Smazat", Ui.ROSE)
		clear.pressed.connect(func():
			_strokes.clear()
			_batch.clear()
			_canvas.queue_redraw()
			input.emit({clear = true}))
		add_child(clear)
	add_child(Ui.label("Kresba je na PC, můžeš pokračovat." if _returned
			else "Písmena a čísla jsou podvod.", 18, Ui.MUTED))


## Pole pro tip je nahoře, aby ho nezakryla klávesnice.
func _build_guess() -> void:
	_guess = LineEdit.new()
	_guess.placeholder_text = "Tvůj tip"
	_guess.max_length = 40
	_guess.custom_minimum_size.y = 72
	_guess.add_theme_font_size_override("font_size", 28)
	_guess.keep_editing_on_text_submit = true
	_guess.text_submitted.connect(func(_t): _send_guess())
	add_child(_guess)
	var b := Ui.button("Hádat", Ui.LEAF)
	b.pressed.connect(_send_guess)
	add_child(b)
	add_child(Ui.label("Tipů je neomezeně. Studu taky.", 20, Ui.MUTED))


func _send_guess() -> void:
	if _guess.text.strip_edges() != "":
		input.emit({guess = _guess.text})
		_guess.text = ""


func _on_canvas(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if _view.twist == "jeden_tah" and not _strokes.is_empty():
				return
			_flush()
			_drawing = true
			_starts = true
			_strokes.append(PackedVector2Array())
			_add_point(event.position)
		elif _drawing:
			_drawing = false
			_flush()
	elif event is InputEventMouseMotion and _drawing:
		_add_point(event.position)


func _add_point(at: Vector2) -> void:
	if _strokes.is_empty():
		return
	var side := minf(_canvas.size.x, _canvas.size.y)
	var p := (at / side).clampf(0.0, 1.0)
	_strokes[-1].append(p)
	_batch.append([snappedf(p.x, 0.001), snappedf(p.y, 0.001)])
	_canvas.queue_redraw()


func _process(delta: float) -> void:
	_send_in -= delta
	if _send_in <= 0.0:
		_send_in = 0.05
		_flush()


func _flush() -> void:
	if _batch.is_empty():
		return
	input.emit({points = _batch.duplicate(), start = _starts})
	_batch.clear()
	_starts = false


func _draw_canvas() -> void:
	var side := minf(_canvas.size.x, _canvas.size.y)
	_canvas.draw_rect(Rect2(0, 0, side, side), Ui.CREAM)
	for s in _strokes:
		if s.size() == 1:
			_canvas.draw_circle(s[0] * side, 4.0, Ui.NIGHT)
		elif s.size() > 1:
			_canvas.draw_polyline(Transform2D.IDENTITY.scaled(Vector2(side, side)) * s, Ui.NIGHT, 6.0, true)
