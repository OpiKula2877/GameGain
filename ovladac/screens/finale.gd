extends PhoneScreen

var _text: Label
var _next: Button


func _build() -> void:
	column.add_child(Ui.spacer())
	column.add_child(Ui.sign("FINÁLE", 80, Ui.GOLD))
	column.add_child(hero("palice", 130.0))
	_text = Ui.label("", 26)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	_next = Ui.button("", Ui.GOLD, 120)
	_next.pressed.connect(func(): action.emit({a = "dalsi"}))
	column.add_child(_next)


func show_view(view: Dictionary) -> void:
	_text.text = view.text
	_next.text = "Rozstřel!" if view.tie else "Vyhlásit krále"
