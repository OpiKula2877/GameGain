extends VBoxContainer

signal input(data: Dictionary)

var _title: Label
var _question: Label
var _options: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 14)
	_title = Ui.label("", 22, Ui.MUTED)
	add_child(_title)
	_question = Ui.label("", 28)
	_question.custom_minimum_size.y = 130
	add_child(_question)
	for i in 4:
		var b := Ui.button("", Ui.PLAYER[1], 90)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): input.emit({choice = i}))
		add_child(b)
		_options.append(b)


func show_view(view: Dictionary) -> void:
	_title.text = "Otázka %d z 5, shody %d" % [view.index + 1, view.matches]
	_question.text = view.q
	var mine: int = view.get("mine", -1)
	for i in 4:
		var b := _options[i]
		b.text = view.options[i]
		b.disabled = mine >= 0 or view.phase != "otazka"
		b.add_theme_stylebox_override("disabled", Ui.box(Ui.GOLD if i == mine else Ui.PLUM))
		b.add_theme_color_override("font_disabled_color", Ui.NIGHT if i == mine else Color(Ui.CREAM, 0.45))
