extends PhoneScreen
## Nic k mačkání, hraje se na PC.

var _title: Label
var _text: Label


func _build() -> void:
	column.add_child(Ui.spacer())
	var eyes := hero("koukej", 170.0)
	eyes.size_flags_stretch_ratio = 1.6
	column.add_child(eyes)
	_title = Ui.heading("Koukej na PC", 38)
	column.add_child(_title)
	_text = Ui.label("", 24)
	column.add_child(_text)
	column.add_child(Ui.spacer())


func show_view(view: Dictionary) -> void:
	_title.text = view.get("title", "Koukej na PC")
	_text.text = view.get("text", "")
