extends PhoneScreen
## Hod Hulivou a co z něj plyne. Hotovo i Stopka jsou stejně velké, nikdo nikoho nenutí.

var _view := {}
var _area: FlingArea


func show_view(view: Dictionary) -> void:
	if view == _view:
		# Stejný pohled přijde i po výpadku, kdy se hod cestou ztratil.
		if not view.rolled:
			_area.enabled = true
		return
	_view = view.duplicate()
	Ui.clear(column)
	if view.rolled:
		_show_result(view)
		return
	column.add_child(Ui.heading("Huliva", 48, Ui.LEAF))
	_area = FlingArea.new("HOĎ HULIVOU", "Švihni nahoru, zatřes telefonem, nebo klepni", "ctyrsten")
	_area.flung.connect(func(_strength):
		_area.enabled = false
		Input.vibrate_handheld(120)
		action.emit({a = "huliva_hod"}))
	column.add_child(_area)


func _show_result(view: Dictionary) -> void:
	column.add_child(Ui.spacer())
	if view.text != "":
		column.add_child(Ui.heading("Suchý trest", 44))
		column.add_child(Ui.neon_panel(Ui.label(view.text, 26), Ui.GOLD, 24))
	else:
		var dose := Ui.row(18)
		dose.alignment = BoxContainer.ALIGNMENT_CENTER
		dose.add_child(Ui.picture("brko", 170.0))
		dose.add_child(Ui.number(str(view.take), 170, Ui.LEAF))
		column.add_child(dose)
		column.add_child(Ui.heading("potah" if view.take == 1 else "potahy", 40, Ui.CREAM))
		if view.take < view.value:
			column.add_child(Ui.label("Padlo %d, ale strop je strop." % view.value, 20, Ui.MUTED))
	column.add_child(Ui.spacer())
	var row := Ui.row(12)
	column.add_child(row)
	for b: Array in [["Hotovo", Ui.LEAF, false], ["Stopka", Ui.CREAM, true]]:
		var button: ChunkyButton = Ui.button(b[0], b[1], 116)
		button.text_size = 28
		button.pressed.connect(func(): action.emit({a = "huliva_konec", stopka = b[2]}))
		row.add_child(button)
	column.add_child(Ui.label("Stopka = vynechat. Nic se neděje a hra jede dál.", 18, Ui.MUTED))
