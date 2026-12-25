extends PhoneScreen

var _title: Label
var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	_title = Ui.label("Koukej na PC", 40)
	column.add_child(_title)
	_text = Ui.label("", 24, Ui.MUTED)
	column.add_child(_text)
	column.add_child(Ui.spacer())


func show_view(view: Dictionary) -> void:
	_title.text = view.get("title", "Koukej na PC")
	_text.text = view.get("text", "")
