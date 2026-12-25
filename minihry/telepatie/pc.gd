extends PcScreen

var _title: Label
var _question: Label
var _options: Array[Label] = []
var _boxes: Array[PanelContainer] = []
var _status: Label


func _init() -> void:
	super(1100.0, 0.82)
	_title = Ui.label("", 28, Ui.MUTED)
	column.add_child(_title)
	_question = Ui.label("", 46)
	column.add_child(_question)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	column.add_child(grid)
	for i in 4:
		var l := Ui.label("", 30)
		var p := Ui.panel(l)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(530, 96)
		grid.add_child(p)
		_options.append(l)
		_boxes.append(p)
	_status = Ui.label("", 32, Ui.GOLD)
	column.add_child(_status)


func show_view(view: Dictionary) -> void:
	_title.text = "Otázka %d z 5     Shody: %d, potřeba 3" % [view.index + 1, view.matches]
	_question.text = view.q
	var choices: Array = view.get("choices", [-1, -1])
	for i in 4:
		_options[i].text = view.options[i]
		var color := Ui.PLUM
		if choices[0] == i and choices[1] == i:
			color = Ui.LEAF.darkened(0.3)
		elif choices[0] == i:
			color = Ui.PLAYER[0].darkened(0.35)
		elif choices[1] == i:
			color = Ui.PLAYER[1].darkened(0.35)
		_boxes[i].add_theme_stylebox_override("panel", Ui.box(color, 22, 16))
	if view.phase != "otazka":
		_status.text = "Jedna mysl!" if choices[0] == choices[1] and choices[0] >= 0 else "Tak nic. Mozky mimo dosah."
	else:
		var n: int = view.answered.count(true)
		_status.text = "%d     %s" % [ceili(view.left), ["Nikdo ještě neodpověděl", "Jeden už ví"][mini(n, 1)]]
