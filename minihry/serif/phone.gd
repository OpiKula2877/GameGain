extends VBoxContainer
## Celý displej je spoušť.

signal input(data: Dictionary)

var _pad: PanelContainer
var _label: Label
var _view := {}
var _cue := 0
var _shown_at := 0
var _score := 0
var _fired_round := 0


func _init() -> void:
	_label = Ui.label("", 60)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pad = Ui.panel(_label)
	_pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pad.gui_input.connect(_on_pad)
	add_child(_pad)
	add_child(Ui.label("Klepni kamkoli, až přijde TEĎ", 20, Ui.MUTED))


func show_view(view: Dictionary) -> void:
	_view = view
	var cue: int = view.cue.get("id", 0)
	if cue != _cue:
		_cue = cue
		_shown_at = 0
	var text: String = view.cue.get("text", "")
	var color := Ui.PLUM
	if cue != 0:
		color = Ui.LEAF if view.cue.green else Ui.ROSE
	elif view.message != "":
		text = view.message
	elif view.phase == "cekani":
		text = "…"
	if _fired_round == view.round and view.message == "":
		text = "Bum."
		color = Ui.PLUM
	_label.text = text
	_label.add_theme_font_size_override("font_size", 64 if cue != 0 else 32)
	_label.add_theme_color_override("font_color", Ui.NIGHT if color != Ui.PLUM else Ui.CREAM)
	_pad.add_theme_stylebox_override("panel", Ui.box(color, 28))
	var total: int = view.score[0] + view.score[1]
	if total != _score:
		_score = total
		Input.vibrate_handheld(80)


func _process(_delta: float) -> void:
	# Povel je na displeji až od prvního snímku po změně.
	if _cue != 0 and _shown_at == 0:
		_shown_at = Time.get_ticks_msec()


func _on_pad(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and _view.has("round") \
			and _view.phase in ["cekani", "falesny", "pravy"] and _fired_round != _view.round:
		_fired_round = _view.round
		var ms := Time.get_ticks_msec() - _shown_at if _shown_at > 0 else 0
		input.emit({round = _view.round, cue = _cue, ms = ms})
