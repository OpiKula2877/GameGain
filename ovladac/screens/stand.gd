extends PhoneScreen

var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	column.add_child(Ui.label("Zlatá palice", 44, Ui.GOLD))
	_text = Ui.label("", 26)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	var yes := Ui.button("Koupit", Ui.GOLD, 120)
	yes.pressed.connect(func(): action.emit({a = "koupit", ano = true}))
	column.add_child(yes)
	var no := Ui.button("Nechat být", Ui.MUTED)
	no.pressed.connect(func(): action.emit({a = "koupit", ano = false}))
	column.add_child(no)


func show_view(view: Dictionary) -> void:
	_text.text = "Stojí %d prachů. Máš %d.%s" % [view.price, view.money,
			"\nLevnější, protože už je načatá." if view.price < Economy.FIRST_PRICE else ""]
