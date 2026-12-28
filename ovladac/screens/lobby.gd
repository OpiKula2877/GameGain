extends PhoneScreen
## Než se na PC vybere nastavení. Hráč zjistí svou barvu.

var _holder: CenterContainer
var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	_holder = CenterContainer.new()
	column.add_child(_holder)
	_text = Ui.label("", 26)
	column.add_child(_text)
	column.add_child(Ui.spacer())


func show_view(view: Dictionary) -> void:
	Ui.clear(_holder)
	var color: Color = Ui.PLAYER[view.player]
	var inside := Ui.column(0)
	inside.add_child(Ui.label("Jsi hráč", 28, Ui.CREAM))
	inside.add_child(Ui.heading(str(view.player + 1), 170, color))
	inside.custom_minimum_size.x = 210
	_holder.add_child(Ui.neon_panel(inside, color, 26))
	_text.text = view.text
