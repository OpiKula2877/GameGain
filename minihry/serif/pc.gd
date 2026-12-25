extends PcScreen

var _score: Label
var _cue: Label
var _box: PanelContainer
var _hint: Label


func _init() -> void:
	super(1000.0, 0.55)
	_score = Ui.label("", 46)
	column.add_child(_score)
	_cue = Ui.label("", 120, Ui.NIGHT)
	_box = Ui.panel(_cue)
	_box.custom_minimum_size.y = 330
	column.add_child(_box)
	_hint = Ui.label("", 30)
	column.add_child(_hint)


func show_view(view: Dictionary) -> void:
	_score.text = "%d : %d" % view.score
	_cue.text = view.cue.get("text", "")
	var color := Color(Ui.PLUM, 0.6)
	if not view.cue.is_empty():
		color = Ui.LEAF if view.cue.green else Ui.ROSE
	_box.add_theme_stylebox_override("panel", Ui.box(color, 30))
	_hint.text = view.message if view.message != "" else "Hraje se na %d" % view.need
