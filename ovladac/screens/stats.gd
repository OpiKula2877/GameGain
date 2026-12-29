extends PhoneScreen

const ROWS := [["brko", "Hozené potahy", "puffs"], ["fajfka", "Vyhrané minihry", "wins"],
		["mince", "Vyděláno", "earned"], ["mince", "Utraceno", "spent"]]

var _title: Label
var _numbers := {}


func _build() -> void:
	column.add_child(Ui.spacer())
	_title = Ui.heading("", 46)
	column.add_child(_title)
	var table := Ui.column(10)
	for r: Array in ROWS:
		var line := Ui.row(12)
		line.add_child(Ui.picture(r[0], 38.0))
		var what := Ui.label(r[1], 24)
		what.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(what)
		_numbers[r[2]] = Ui.number("", 28)
		line.add_child(_numbers[r[2]])
		table.add_child(line)
	column.add_child(Ui.neon_panel(table, Ui.NEON, 22))
	column.add_child(Ui.spacer())
	var again := Ui.button("Odveta", Ui.LEAF, 120)
	again.pressed.connect(func(): action.emit({a = "odveta"}))
	column.add_child(again)
	var end := Ui.button("Konec", Ui.MUTED, 76)
	end.pressed.connect(func(): action.emit({a = "konec"}))
	column.add_child(end)


func show_view(view: Dictionary) -> void:
	_title.text = view.get("king", "Král kopce") + "!" if view.won else "Pro dnešek dole."
	_title.add_theme_color_override("font_color", Ui.GOLD if view.won else Ui.MUTED)
	for key: String in _numbers:
		_numbers[key].text = str(view[key])
