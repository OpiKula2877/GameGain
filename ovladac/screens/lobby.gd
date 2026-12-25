extends PhoneScreen

var _title: Label
var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	_title = Ui.label("", 40)
	column.add_child(_title)
	_text = Ui.label("", 24, Ui.MUTED)
	column.add_child(_text)
	column.add_child(Ui.spacer())


func show_view(view: Dictionary) -> void:
	_title.text = "Jsi hráč %d" % (view.player + 1)
	_title.add_theme_color_override("font_color", Ui.PLAYER[view.player])
	_text.text = view.text
