extends PhoneScreen

var _view := {}
var _area: FlingArea


func _build() -> void:
	pass


func show_view(view: Dictionary) -> void:
	if view == _view:
		# Stejný pohled přijde i po výpadku, kdy se hod cestou ztratil.
		if not view.rolled:
			_area.enabled = true
		return
	_view = view.duplicate()
	Ui.clear(column)
	if not view.rolled:
		column.add_child(Ui.label("Huliva", 48, Ui.LEAF))
		_area = FlingArea.new("HOĎ HULIVOU")
		_area.flung.connect(func(_strength):
			_area.enabled = false
			Input.vibrate_handheld(120)
			action.emit({a = "huliva_hod"}))
		column.add_child(_area)
		return
	column.add_child(Ui.spacer())
	if view.text != "":
		column.add_child(Ui.label("Suchý trest", 40, Ui.GOLD))
		column.add_child(Ui.label(view.text, 26))
	else:
		column.add_child(Ui.label(str(view.take), 150, Ui.LEAF))
		column.add_child(Ui.label("potah" if view.take == 1 else "potahy", 34))
		if view.take < view.value:
			column.add_child(Ui.label("Padlo %d, ale strop je strop." % view.value, 20, Ui.MUTED))
	column.add_child(Ui.spacer())
	var row := Ui.row(12)
	column.add_child(row)
	for b: Array in [["Hotovo", Ui.LEAF, false], ["Stopka", Ui.CREAM, true]]:
		var button := Ui.button(b[0], b[1], 110)
		button.pressed.connect(func(): action.emit({a = "huliva_konec", stopka = b[2]}))
		row.add_child(button)
	column.add_child(Ui.label("Stopka = vynechat. Nic se neděje a hra jede dál.", 18, Ui.MUTED))
