extends PhoneScreen
## Pravidla před minihrou: čím se hraje, jedna věta a o co jde.

var _view := {}
var _ok: Button


func show_view(view: Dictionary) -> void:
	var fixed := func(v: Dictionary) -> Array: return [v.get("title"), v.get("rules"), v.get("stake")]
	var fresh: bool = fixed.call(view) != fixed.call(_view)
	_view = view
	if fresh:
		_turned()
	_ok.disabled = view.ready
	_ok.text = "Čekáme na druhého" if view.ready else "Jdeme na to"


func _turned() -> void:
	if _view.is_empty():
		return
	Ui.clear(column)
	column.add_theme_constant_override("separation", 14)
	_ok = Ui.button("Jdeme na to", Ui.LEAF, 88 if wide else 120)
	_ok.pressed.connect(func(): action.emit({a = "pripraven"}))
	if wide:
		_lay_wide()
	else:
		_lay_tall()
	_ok.disabled = _view.ready
	_ok.text = "Čekáme na druhého" if _view.ready else "Jdeme na to"


func _lay_tall() -> void:
	column.add_child(Ui.heading(_view.title, 42))
	column.add_child(_tags(17))
	column.add_child(_controls(110.0))
	column.add_child(_rules())
	if _view.get("landscape", false):
		column.add_child(_turn_hint())
	column.add_child(_ok)


## Vlevo ikony, vpravo co se dělá. Tlačítko je pod pravým palcem.
func _lay_wide() -> void:
	var row := Ui.row(22)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(row)
	var left := Ui.column(6)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(_controls(110.0))
	left.add_child(_turn_hint())
	row.add_child(left)
	var right := Ui.column(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(Ui.heading(_view.title, 34))
	right.add_child(_tags(16))
	right.add_child(Ui.spacer())
	right.add_child(_rules())
	right.add_child(Ui.spacer())
	right.add_child(_ok)
	row.add_child(right)


func _tags(size: int) -> Control:
	var tags := Ui.row(14)
	tags.alignment = BoxContainer.ALIGNMENT_CENTER
	tags.add_child(Ui.kind_badge(_view.kind, size))
	tags.add_child(Ui.badge(_view.stake, Ui.GOLD, size))
	return tags


func _rules() -> Control:
	var rules := Ui.label(_view.rules, 21 if wide or _view.rules.length() >= 90 else 24)
	var tip: String = _view.get("tip", "")
	if tip == "":
		return rules
	var both := Ui.column(8)
	both.add_child(rules)
	both.add_child(Ui.label(tip, 19, Ui.GOLD))
	return both


func _turn_hint() -> Control:
	var line := Ui.row(10)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(Ui.picture("otoc", 58.0))
	line.add_child(Ui.label_line("Drž telefon na šířku", 20, Ui.GOLD))
	return line


## Ikony vyrostou podle toho, kolik místa na displeji zbude.
func _controls(least: float) -> Control:
	var out := Ui.controls(_view.get("controls", []), least)
	out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for one: Control in out.get_children():
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.get_child(0).size_flags_vertical = Control.SIZE_EXPAND_FILL
	return out
