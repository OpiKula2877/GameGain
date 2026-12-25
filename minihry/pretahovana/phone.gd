extends VBoxContainer

signal input(data: Dictionary)

var _title: Label
var _buttons: Array[Button] = []


func _init() -> void:
	add_theme_constant_override("separation", 16)
	_title = Ui.label("", 36, Ui.GOLD)
	add_child(_title)
	var row := Ui.row(12)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(row)
	for side: String in ["L", "P"]:
		var b := Ui.button("LEVÁ" if side == "L" else "PRAVÁ", Ui.EMBER if side == "L" else Ui.PLAYER[1])
		b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		# Stisk místo puštění, ať se neztrácí rychlé klepání.
		b.action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS
		b.pressed.connect(func(): input.emit({side = side}))
		row.add_child(b)
		_buttons.append(b)


func show_view(view: Dictionary) -> void:
	if view.over:
		_title.text = "Dost!"
	elif view.ready_in > 0.0:
		_title.text = "Připravit… %d" % ceili(view.ready_in)
	else:
		_title.text = "TAHEJ! %d" % ceili(view.left)
	for b in _buttons:
		b.disabled = view.over or view.ready_in > 0.0
