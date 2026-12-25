extends PhoneScreen

var _title: Label
var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	_title = Ui.label("", 42, Ui.GOLD)
	column.add_child(_title)
	_text = Ui.label("", 24)
	column.add_child(_text)
	column.add_child(Ui.spacer())
	var again := Ui.button("Odveta", Ui.LEAF, 120)
	again.pressed.connect(func(): action.emit({a = "odveta"}))
	column.add_child(again)
	var end := Ui.button("Konec", Ui.MUTED)
	end.pressed.connect(func(): action.emit({a = "konec"}))
	column.add_child(end)


func show_view(view: Dictionary) -> void:
	_title.text = "Král kopce!" if view.won else "Pro dnešek dole."
	_text.text = "Hozené potahy: %d\nVyhrané minihry: %d\nVyděláno: %d\nUtraceno: %d" \
			% [view.puffs, view.wins, view.earned, view.spent]
