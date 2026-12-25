class_name SettingsScreen
extends PcScreen
## Nastavení partie myší na PC.

signal start(settings: Dictionary)
signal resume

const LENGTHS := {30: "Krátká", 45: "Střední", 60: "Dlouhá"}

var _values := GameState.DEFAULTS.duplicate()


func _init(can_resume: bool) -> void:
	super(980.0, 1.0)
	column.add_child(Ui.label("Jak moc to dneska přeženeme?", 44, Ui.LEAF))
	_choice("Mapa", "length", [30, 45, 60], ["Krátká", "Střední", "Dlouhá"])
	_choice("Rvačka po kolika kolech", "interval", [1, 2, 3], ["1", "2", "3"])
	_choice("Strop potahů na hráče", "cap", [5, 8, 10, 15], ["5", "8", "10", "15"])
	_choice("Pomoc pro prohrávajícího", "handicap", [true, false], ["Ano", "Ne"])
	var row := Ui.row()
	column.add_child(row)
	if can_resume:
		var r := Ui.button("Pokračovat v rozehrané", Ui.GOLD, 80)
		r.pressed.connect(func(): resume.emit())
		row.add_child(r)
	var b := Ui.button("Nová hra", Ui.LEAF, 80)
	b.pressed.connect(func(): start.emit(_values.duplicate()))
	row.add_child(b)


func _choice(title: String, key: String, values: Array, names: Array) -> void:
	var row := Ui.row(12)
	var l := Ui.label(title, 24)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size.x = 380
	row.add_child(l)
	var group := ButtonGroup.new()
	for i in values.size():
		var b := Ui.button(names[i], Ui.PLUM, 60)
		b.add_theme_color_override("font_color", Ui.CREAM)
		b.add_theme_color_override("font_hover_color", Ui.CREAM)
		b.add_theme_stylebox_override("pressed", Ui.box(Ui.EMBER))
		b.add_theme_stylebox_override("hover_pressed", Ui.box(Ui.EMBER))
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = values[i] == _values[key]
		b.toggled.connect(func(on: bool):
			if on:
				_values[key] = values[i])
		row.add_child(b)
	column.add_child(row)
