extends PhoneScreen

var _buttons := {}


func _build() -> void:
	column.add_child(Ui.label("Kým budeš?", 36))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	column.add_child(grid)
	for p: Dictionary in Data.read("postavy"):
		var b := Ui.button(p.name, Color(p.color), 120)
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func(): action.emit({a = "figurka", id = p.id}))
		grid.add_child(b)
		_buttons[p.id] = b


func show_view(view: Dictionary) -> void:
	for id: String in _buttons:
		var b: Button = _buttons[id]
		b.disabled = id == view.taken
		b.text = Data.pawn(id).name + ("\n(tvoje)" if id == view.mine else "")
