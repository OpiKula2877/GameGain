extends PhoneScreen

var _text: Label
var _yes: Button
var _no: Button


func _build() -> void:
	column.add_child(Ui.spacer())
	column.add_child(Ui.label("Zlatá palice", 44, Ui.GOLD))
	_text = Ui.label("", 26)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	_yes = Ui.button("Koupit", Ui.GOLD, 120)
	_yes.pressed.connect(func(): action.emit({a = "koupit", ano = true}))
	column.add_child(_yes)
	_no = Ui.button("Nechat být", Ui.MUTED)
	_no.pressed.connect(func(): action.emit({a = "koupit", ano = false}))
	column.add_child(_no)


func show_view(view: Dictionary) -> void:
	_text.text = "Stojí %d prachů. Máš %d.%s" % [view.price, view.money,
			"\nLevnější, protože už je načatá." if view.price < Economy.FIRST_PRICE else ""]
	if view.missing > 0:
		_text.text += "\nChybí ti %d." % view.missing
	_yes.visible = view.missing == 0
	_no.text = "Nechat být" if view.missing == 0 else "Jít dál"
